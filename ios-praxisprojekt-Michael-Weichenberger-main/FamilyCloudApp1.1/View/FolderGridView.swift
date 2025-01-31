//
//  FolderGridView.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 20.11.24.
//


import SwiftUI


struct FolderGridView: View {
    @Binding var folders: [Folder]
    var buttonColor: Color
    var folderViewModel: FolderViewModel
    var familyCode: String
    var deleteFolderAction: (String) -> Void
    

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
            ForEach(folders) { folder in
                NavigationLink(destination: ImageView(
                    folderViewModel: folderViewModel,
                    folderName: folder.name,
                    familyCode: familyCode
                )) {

                    ZStack {
                        Rectangle()
                            .fill(buttonColor.opacity(0.2))
                            .frame(height: 150)
                            .cornerRadius(10)
                            .shadow(radius: 5)
                            .overlay(
                                VStack {
                                    Text(folder.name)
                                        .font(.headline)
                                        .foregroundColor(.black)
                                    Text("Erstellt von: \(folder.addedBy)")
                                        .font(.subheadline)
                                        .foregroundColor(.gray)
                                        .padding(.top, 5)
                                }
                                .padding()
                            )

                        // Overlay für zusätzliche Aktionen (z.B. Löschen)
                        VStack {
                            HStack {
                                Spacer()
                                Button(action: {
                                    if let folderID = folder.id {
                                        deleteFolderAction(folderID)
                                    }
                                }) {
                                    Image(systemName: "trash.fill")
                                        .foregroundColor(buttonColor)
                                        .font(.title2)
                                        .padding(10)
                                }
                            }
                            Spacer()
                        }
                        .padding(10)
                    }
                }
            }
        }
    }
}


#Preview {
    FolderGridView(
        folders: .constant([
            Folder(name: "Urlaub", addedBy: "Max"),
            Folder(name: "Geburtstag", addedBy: "Anna")
        ]),
        buttonColor: Color(red: 0.78, green: 0.67, blue: 0.67),
        folderViewModel: FolderViewModel(),
        familyCode: "DeinFamilyCode",
        deleteFolderAction: { folderID in
            print("Ordner mit ID \(folderID) wurde gelöscht") 
        }
    )
}
