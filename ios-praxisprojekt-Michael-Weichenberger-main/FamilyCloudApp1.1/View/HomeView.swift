//
//  HomeView.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 05.11.24.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var folderViewModel = FolderViewModel()
    @State private var showFolderAlert = false
    @State private var selectedImage: UIImage? = nil
    @EnvironmentObject var authViewModel: AuthViewModel
    private let buttonColor = Color(red: 0.78, green: 0.67, blue: 0.67)

    var body: some View {
        NavigationStack {
            ZStack {
                VStack {
                    HStack {
                        Spacer()

                        // Titel "Ordner"
                        Text("Ordner")
                            .font(.headline)
                            .foregroundColor(buttonColor)
                            .padding(.leading, -10)
                        Spacer()

                        // Button zum Hinzufügen eines neuen Ordners
                        Button(action: {
                            showFolderAlert.toggle()
                        }) {
                            // Plus-Button
                            Circle()
                                .fill(buttonColor)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Image(systemName: "plus")
                                        .foregroundColor(.white)
                                        .font(.title2)
                                )
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)

                    // ScrollView für die Anzeige der Ordner
                    ScrollView {
                        if folderViewModel.folders.isEmpty {
                            Text("Klicken Sie auf das Plus, um einen neuen Ordner zu erstellen.")
                                .foregroundColor(.gray)
                                .padding()
                        } else {
                            // FolderGridView, um die Ordner anzuzeigen
                            FolderGridView(
                                folders: $folderViewModel.folders,
                                buttonColor: buttonColor,
                                folderViewModel: folderViewModel,
                                familyCode: authViewModel.user?.familyCode ?? "unknownFamilyCode",
                                deleteFolderAction: deleteFolder
                            )
                        }
                    }
                }
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    // ToolbarItem für die Navigation zur SettingsView
                    ToolbarItem(placement: .navigationBarTrailing) {
                        NavigationLink(destination: SettingsView()) {
                            Image(systemName: "gearshape.fill")
                                .foregroundColor(buttonColor)
                                .font(.title)
                        }
                    }
                }
                // Overlay für den Ordner-Erstellungs-Alert
                .overlay(
                    showFolderAlert ? AnyView(
                        FolderAlertView(
                            showFolderAlert: $showFolderAlert,
                            folderViewModel: folderViewModel,
                            selectedImage: $selectedImage,
                            userID: authViewModel.user?.userID ?? "unknownUserID",
                            familyCode: authViewModel.user?.familyCode ?? "unknownFamilyCode"
                        )
                    ) : AnyView(EmptyView()),
                    alignment: .bottom
                )
                .onAppear {
                    // Lade Ordner, wenn der Benutzer authentifiziert ist
                    if let familyCode = authViewModel.user?.familyCode, !familyCode.isEmpty {
                        folderViewModel.loadFolders(familyCode: familyCode)
                    }
                }
            }
        }
    }
    
    // Funktion zum Löschen eines Ordners
    private func deleteFolder(folderID: String) {
        if let familyCode = authViewModel.user?.familyCode {
            folderViewModel.deleteFolder(familyCode: familyCode, folderID: folderID) { success, errorMessage in
                if success {
                    print("Ordner erfolgreich gelöscht.")
                } else {
                    if let errorMessage = errorMessage {
                        print("Fehler: \(errorMessage)")
                    }
                }
            }
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(AuthViewModel())
}
