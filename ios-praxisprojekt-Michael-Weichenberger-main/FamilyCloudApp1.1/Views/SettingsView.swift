import FamilyCore
import SwiftUI

/// Familie, Einladungscode, Mitglieder und das eigene Konto.
struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @Environment(SessionStore.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var confirmSignOut = false
    @State private var confirmDelete = false
    @State private var copied = false

    var body: some View {
        NavigationStack {
            Form {
                if let family = session.family {
                    Section {
                        LabeledContent("Einladungscode") {
                            Text(InviteCode.formatted(family.inviteCode))
                                .font(.body.monospaced().weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .textSelection(.enabled)
                                .accessibilityIdentifier("settings.code")
                        }
                        Button(copied ? "Kopiert" : "Code kopieren", systemImage: copied ? "checkmark" : "doc.on.doc") {
                            UIPasteboard.general.string = InviteCode.formatted(family.inviteCode)
                            copied = true
                        }
                        ShareLink(item: "Komm in unsere Family Cloud „\(family.name)“. Der Einladungscode lautet \(InviteCode.formatted(family.inviteCode)).") {
                            Label("Code weitergeben", systemImage: "square.and.arrow.up")
                        }
                    } header: {
                        Text(family.name)
                    } footer: {
                        Text("Wer den Code kennt, sieht alle Fotos der Familie. Gib ihn nur an Menschen weiter, die dazugehören.")
                    }

                    Section("Mitglieder") {
                        ForEach(session.members) { member in
                            LabeledContent(member.name) {
                                if member.id == session.user?.id {
                                    Text("Du")
                                } else if member.isGuest {
                                    Text("Gast")
                                }
                            }
                        }
                    }
                }

                Section {
                    if let user = session.user {
                        LabeledContent("Name", value: user.name)
                        LabeledContent("Konto", value: user.email ?? "Gast, ohne Konto")
                    }
                    Button("Abmelden") {
                        if session.user?.isGuest == true { confirmSignOut = true } else { signOut() }
                    }
                    .accessibilityIdentifier("settings.signOut")
                    if session.user?.isGuest == false {
                        Button("Konto löschen", role: .destructive) { confirmDelete = true }
                            .accessibilityIdentifier("settings.deleteAccount")
                    }
                } header: {
                    Text("Konto")
                } footer: {
                    if app.isDemo {
                        Text("Demo-Modus: Alles liegt nur im Arbeitsspeicher und ist nach dem Beenden der App weg.")
                    }
                }

                Section("Rechtliches") {
                    Link("Nutzungsbedingungen", destination: Legal.terms)
                    Link("Datenschutzerklärung", destination: Legal.privacyPolicy)
                        .accessibilityIdentifier("settings.privacy")
                }

                if let error = session.errorMessage {
                    Section { MessageRow(text: error) }
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                        .accessibilityIdentifier("settings.done")
                }
            }
            .confirmationDialog("Als Gast abmelden?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("Trotzdem abmelden", role: .destructive) { signOut() }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Um wieder hineinzukommen, brauchst du den Einladungscode.")
            }
            .confirmationDialog("Konto wirklich löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Konto löschen", role: .destructive) {
                    Task { if await session.deleteAccount() { dismiss() } }
                }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Dein Konto und deine Mitgliedschaft werden entfernt. Die Fotos bleiben der Familie erhalten. Bist du das letzte Mitglied, werden auch die Familie und alle ihre Fotos gelöscht.")
            }
            .task { await session.loadMembers() }
            .disabled(session.isBusy)
        }
    }

    private func signOut() {
        Task { if await session.signOut() { dismiss() } }
    }
}
