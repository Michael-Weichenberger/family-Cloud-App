//
//  SettingsView.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 11.11.24.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false
    @Environment(\.colorScheme) var colorScheme
    @State private var shouldNavigateToWelcomeView = false

    // Funktion zum Aktualisieren des Farbschemas
    private func updateColorScheme() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            windowScene.keyWindow?.overrideUserInterfaceStyle = isDarkMode ? .dark : .light
        }
    }

    var body: some View {
        NavigationStack {
            VStack {
                Form {
                    // Familiencode Abschnitt
                    Section(header: Text("Familiencode")
                                .foregroundColor(colorScheme == .dark ? .white : .black)) {
                        Text(authViewModel.user?.familyCode ?? "Nicht verfügbar")
                            .font(.headline)
                            .foregroundColor(colorScheme == .dark ? .white : .black)
                    }

                    // E-Mail-Adresse Abschnitt
                    Section(header: Text("Angemeldete E-Mail-Adresse")
                                .foregroundColor(colorScheme == .dark ? .white : .black)) {
                        Text(authViewModel.user?.email ?? "Nicht angemeldet")
                            .font(.headline)
                            .foregroundColor(colorScheme == .dark ? .white : .black)
                    }

                    // Darstellung Abschnitt
                    Section(header: Text("Darstellung")
                                .foregroundColor(colorScheme == .dark ? .white : .black)) {
                        Toggle(isOn: $isDarkMode) {
                            Text("Dark Mode")
                                .foregroundColor(colorScheme == .dark ? .white : .black)
                        }
                        .onChange(of: isDarkMode) { _ in
                            updateColorScheme()
                        }
                    }

                    // Abmeldungsabschnitt
                    Section {
                        Button(action: {
                            authViewModel.logout()
                            shouldNavigateToWelcomeView = true
                        }) {
                            Text("Abmelden")
                                .foregroundColor(.red)
                                .fontWeight(.bold)
                        }
                    }
                }
                .navigationTitle("Einstellungen")
                .onAppear {
                    updateColorScheme()
                }
            }
            .navigationDestination(isPresented: $shouldNavigateToWelcomeView) {
                WelcomeView()
            }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AuthViewModel())
}
