import FamilyCore
import SwiftUI

/// Anmelden, Konto anlegen oder als Gast mit Einladungscode beitreten.
struct WelcomeView: View {
    /// Im Oberflächentest bleibt der Passwort-Vorschlag von iOS aus, er verschluckt sonst die Eingabe.
    static let isUnderTest = ProcessInfo.processInfo.arguments.contains("-uitest")

    private enum Mode: String, CaseIterable, Identifiable {
        case signIn = "Anmelden"
        case register = "Neu hier"
        case guest = "Als Gast"
        var id: Self { self }
    }

    private enum Field { case name, email, password, code }

    @Environment(AppModel.self) private var app
    @Environment(SessionStore.self) private var session
    @State private var mode: Mode = .signIn
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var code = ""
    /// Die Zustimmung zu den Nutzungsbedingungen. Sie steht anfangs aus und gilt nicht für später.
    @State private var acceptedTerms = false
    @State private var termsMissing = false
    @FocusState private var focus: Field?

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                header
                SegmentBar(options: Mode.allCases.map { (value: $0, label: $0.rawValue) }, selection: $mode)

                VStack(spacing: 12) {
                    if mode != .signIn {
                        TextField("Dein Name", text: $name)
                            .textContentType(.name)
                            .focused($focus, equals: .name)
                            .fieldStyle()
                            .accessibilityIdentifier("welcome.name")
                    }
                    if mode == .guest {
                        TextField("Einladungscode", text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.body.monospaced())
                            .focused($focus, equals: .code)
                            .fieldStyle()
                            .accessibilityIdentifier("welcome.code")
                    } else {
                        TextField("E-Mail", text: $email)
                            .keyboardType(.emailAddress)
                            .textContentType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focus, equals: .email)
                            .fieldStyle()
                            .accessibilityIdentifier("welcome.email")
                        SecureField(mode == .register ? "Passwort, mindestens 8 Zeichen" : "Passwort", text: $password)
                            // Im Demo-Modus gibt es kein echtes Konto, also auch kein Passwort zum Sichern.
                            .textContentType(app.isDemo || WelcomeView.isUnderTest ? nil : (mode == .register ? .newPassword : .password))
                            .focused($focus, equals: .password)
                            .fieldStyle()
                            .accessibilityIdentifier("welcome.password")
                    }
                }
                .onSubmit(advance)

                VStack(spacing: 14) {
                    if mode != .signIn { termsRow }
                    if termsMissing, !acceptedTerms, mode != .signIn {
                        MessageRow(text: "Bitte stimme zuerst den Nutzungsbedingungen zu.")
                    } else if let error = session.errorMessage { MessageRow(text: error) }
                    if let notice = session.notice { MessageRow(text: notice, kind: .notice) }
                    Button(action: submit) {
                        if session.isBusy { ProgressView().tint(Theme.onAccent) } else { Text(actionTitle) }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(session.isBusy)
                    .accessibilityIdentifier("welcome.submit")

                    if mode == .signIn {
                        Button("Passwort vergessen?") {
                            Task { await session.sendPasswordReset(email: email) }
                        }
                        .font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("welcome.reset")
                    }
                    Text(hint)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSoft)
                        .multilineTextAlignment(.center)
                    Link("Datenschutzerklärung", destination: Legal.privacyPolicy)
                        .font(.footnote)
                        .accessibilityIdentifier("welcome.privacy")
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: mode) {
            session.errorMessage = nil
            session.notice = nil
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                BrandMark(size: 38)
                Text("Family Cloud")
                    .font(Theme.title(.headline))
                Spacer()
            }
            PhotoStackArt()
                .frame(height: 150)
                .padding(.vertical, 4)
            PageTitle("Eure Fotos.\n", accent: "Nur für die Familie.")
            Text("Alben anlegen, Fotos teilen, Oma und Opa per Code einladen.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSoft)
            if app.isDemo {
                Text("Demo-Modus: ohne Server, Code der Beispielfamilie \(InviteCode.formatted(DemoBackend.sampleInviteCode))")
                    .font(.footnote)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.08), in: .rect(cornerRadius: 14, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line) }
                    .accessibilityIdentifier("welcome.demo")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var actionTitle: String {
        switch mode {
        case .signIn: "Anmelden"
        case .register: "Konto anlegen"
        case .guest: "Beitreten"
        }
    }

    private var hint: String {
        switch mode {
        case .signIn: "Nach dem Anmelden bleibst du auf diesem Gerät angemeldet."
        case .register: "Danach gründest du eine Familie oder trittst einer bei."
        case .guest: "Ohne Konto dabei. Nach dem Abmelden brauchst du den Code erneut."
        }
    }

    /// Die Eingabetaste springt ins nächste Feld und schickt erst im letzten ab.
    private func advance() {
        switch (mode, focus) {
        case (.register, .name), (.signIn, .email), (.register, .email): focus = focus == .name ? .email : .password
        case (.guest, .name): focus = .code
        default: submit()
        }
    }

    /// Ohne ausdrückliche Zustimmung gibt es kein Konto und keinen Gastzugang.
    private var termsRow: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                acceptedTerms.toggle()
            } label: {
                Image(systemName: acceptedTerms ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(acceptedTerms ? Theme.accent : Theme.textSoft)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Nutzungsbedingungen zustimmen")
            .accessibilityValue(acceptedTerms ? "zugestimmt" : "nicht zugestimmt")
            .accessibilityIdentifier("welcome.terms")
            VStack(alignment: .leading, spacing: 4) {
                Text("Ich stimme den Nutzungsbedingungen zu. Anstößige Inhalte und Belästigung werden nicht geduldet.")
                Link("Nutzungsbedingungen lesen", destination: Legal.terms)
            }
            .font(.footnote)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func submit() {
        focus = nil
        guard mode == .signIn || acceptedTerms else {
            termsMissing = true
            return
        }
        Task {
            switch mode {
            case .signIn: await session.signIn(email: email, password: password)
            case .register: await session.register(name: name, email: email, password: password)
            case .guest: await session.joinAsGuest(name: name, code: code)
            }
        }
    }
}

#Preview {
    let app = AppModel.preview
    WelcomeView()
        .environment(app)
        .environment(app.session)
}
