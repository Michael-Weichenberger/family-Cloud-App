//
//  FamilyCloudApp1_1App.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 05.11.24.
//

import SwiftUI
import FirebaseCore

@main
struct FamilyCloudApp1_1App: App {
    // Initialisiere das AuthViewModel, das für die Authentifizierung verantwortlich ist
    @StateObject private var authViewModel = AuthViewModel()

    // Initialisierungsfunktion, die Firebase bei App-Start konfiguriert
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            // Übergibt das AuthViewModel an die View-Hierarchie, damit es in den Views verwendet werden kann
            WelcomeView()
                .environmentObject(authViewModel)
        }
    }
}
