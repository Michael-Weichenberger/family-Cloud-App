import FamilyCore
import SwiftUI

/// Nach dem Registrieren: eine Familie gründen oder mit einem Code einer beitreten.
struct FamilySetupView: View {
    let userName: String

    @Environment(SessionStore.self) private var session
    @State private var familyName = ""
    @State private var code = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    PageTitle("Hallo ", accent: "\(userName).")
                    Text("Zu welcher Familie gehörst du?")
                        .foregroundStyle(Theme.textSoft)
                }
                .padding(.top, 32)

                card(title: "Neue Familie gründen", text: "Du bekommst einen Einladungscode, den du weitergeben kannst.") {
                    TextField("Name der Familie", text: $familyName)
                        .fieldStyle()
                        .accessibilityIdentifier("setup.familyName")
                        .submitLabel(.done)
                        .onSubmit { Task { await session.createFamily(name: familyName) } }
                    Button("Familie gründen") {
                        Task { await session.createFamily(name: familyName) }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("setup.create")
                }

                card(title: "Einer Familie beitreten", text: "Jemand aus der Familie findet den Code in den Einstellungen.") {
                    TextField("Einladungscode", text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.body.monospaced())
                        .fieldStyle()
                        .accessibilityIdentifier("setup.code")
                    Button("Beitreten") {
                        Task { await session.joinFamily(code: code) }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("setup.join")
                }

                if let error = session.errorMessage { MessageRow(text: error) }

                Button("Abmelden") {
                    Task { await session.signOut() }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
            .disabled(session.isBusy)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func card(title: String, text: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(Theme.title(.title3))
            Text(text).font(.subheadline).foregroundStyle(Theme.textSoft)
            content()
        }
        .cardSurface()
    }
}

#Preview {
    let app = AppModel.preview
    FamilySetupView(userName: "Anna")
        .environment(app)
        .environment(app.session)
        .atmosphere()
}
