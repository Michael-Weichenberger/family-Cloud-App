//
//  FolderAlertView.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 19.11.24.
//


import SwiftUI
import FirebaseFirestore


struct FolderAlertView: View {
    @Binding var showFolderAlert: Bool
    @ObservedObject var folderViewModel: FolderViewModel
    @Binding var selectedImage: UIImage?
    let buttonColor = Color(red: 0.78, green: 0.67, blue: 0.67)
    var userID: String
    var familyCode: String
    
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .edgesIgnoringSafeArea(.all)
                .onTapGesture {
                    showFolderAlert = false
                }
            
            VStack(spacing: 20) {
                // Titel des Alerts
                Text("Neuen Ordner erstellen")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(buttonColor)
                    .padding(.top, 20)
                
                // Textfeld für den Ordnernamen
                TextField("Ordnername hier eingeben", text: $folderViewModel.folderName)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                    .shadow(radius: 5)
                
                // Textfeld für den Namen des Erstellers
                TextField("Dein Name hier", text: $folderViewModel.addedBy)
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                    .shadow(radius: 5)
                
                HStack {
                    // Abbrechen-Button zum Schließen des Alerts
                    Button("Abbrechen") {
                        showFolderAlert = false
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(10)
                    .foregroundColor(.gray)
                    
                    // Hinzufügen-Button zum Erstellen eines Ordners
                    Button("Hinzufügen") {
                        // Validierung der Eingaben
                        if folderViewModel.folderName.isEmpty || folderViewModel.addedBy.isEmpty {
                            folderViewModel.errorMessage = "Bitte füllen Sie beide Felder aus."
                            return
                        }
                        
                        // Ordnererstellung über das ViewModel
                        folderViewModel.addFolder(
                            familyCode: familyCode,
                            folderName: folderViewModel.folderName,
                            addedBy: folderViewModel.addedBy
                        ) { _ in
                            showFolderAlert = false
                            folderViewModel.loadFolders(familyCode: familyCode)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(buttonColor)
                    .cornerRadius(10)
                    .foregroundColor(.white)
                }
            }
            .padding()
            .frame(maxWidth: 350, maxHeight: 300)
            .background(Color.white)
            .cornerRadius(15)
            .shadow(radius: 20)
            .zIndex(1)
        }
        .animation(.easeInOut, value: showFolderAlert)
    }
}


#Preview {
    FolderAlertView(
        showFolderAlert: .constant(true),
        folderViewModel: FolderViewModel(),
        selectedImage: .constant(nil),
        userID: "mockUserID",
        familyCode: "mockFamilyCode"  // Beispiel Familiencode
    )
}
