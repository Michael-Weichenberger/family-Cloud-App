//
//  FolderViewModel.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 12.11.24.
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import SwiftUI

class FolderViewModel: ObservableObject {
    private let db = Firestore.firestore()
    private let storage = Storage.storage().reference()
    
    @Published var folders = [Folder]()
    @Published var folderName = ""
    @Published var addedBy = ""
    @Published var errorMessage: String? = nil
    @Published var successMessage: String? = nil
    @Published var selectedImage: UIImage? = nil
    @Published var selectedImages = [ImageModel]()
    
    // Funktion, um die Ordner für die Familie zu laden
    func loadFolders(familyCode: String) {
        print("FamilyCode: \(familyCode)loadFolders")
        db.collection("families")
            .document(familyCode)
            .collection("folders")
            .getDocuments { snapshot, error in
                if let error = error {
                    self.errorMessage = "Fehler beim Laden der Ordner: \(error.localizedDescription)"
                    return
                }
                
                self.folders = snapshot?.documents.compactMap { doc in
                    do {
                        let folder = try doc.data(as: Folder.self)
                        return folder
                    } catch {
                        return nil
                    }
                } ?? []
            }
    }
    
    // Funktion zum Hinzufügen eines Ordners ohne Bild
    func addFolder(familyCode: String, folderName: String, addedBy: String, completion: @escaping (String?) -> Void) {
        let folder = Folder(name: folderName, addedBy: addedBy, familyCode: familyCode)
        addFolderToFirestore(folder: folder, familyCode: familyCode, completion: completion)
    }
    
    // Funktion zum Hinzufügen eines Ordners ohne Bild zu Firestore
    private func addFolderToFirestore(folder: Folder, familyCode: String, completion: @escaping (String?) -> Void) {
        print("Add Folder Familycode: \(familyCode)")
        let folderData: [String: Any] = [
            "name": folder.name,
            "addedBy": folder.addedBy,
            "familyCode": familyCode,
            "createdAt": FieldValue.serverTimestamp(),
            "images": [String]()
        ]

        db.collection("families")
            .document(familyCode)
            .collection("folders")
            .addDocument(data: folderData) { error in
                if let error = error {
                    print("Fehler beim Hinzufügen des Ordners: \(error.localizedDescription)")
                    completion(nil)
                } else {
                    print("Ordner erfolgreich hinzugefügt.")
                    completion(folder.name)
                }
            }
    }
    
    // Funktion zum Speichern eines Bildes in einem Ordner
    func saveImageToFolder(familyCode: String, folderID: String, image: UIImage, completion: @escaping (Bool, String?) -> Void) {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            self.errorMessage = "Fehler beim Konvertieren des Bildes."
            completion(false, "Fehler beim Konvertieren des Bildes.")
            return
        }
        
        let imageName = UUID().uuidString + ".jpg"
        let imageRef = storage.child("images/\(familyCode)/\(folderID)/\(imageName)")
        
        imageRef.putData(imageData, metadata: nil) { _, error in
            if let error = error {
                self.errorMessage = "Fehler beim Hochladen des Bildes: \(error.localizedDescription)"
                completion(false, self.errorMessage)
                return
            }
            
            imageRef.downloadURL { url, error in
                if let error = error {
                    self.errorMessage = "Fehler beim Abrufen der Bild-URL: \(error.localizedDescription)"
                    completion(false, self.errorMessage)
                    return
                }
                
                guard let imageURL = url?.absoluteString else {
                    self.errorMessage = "Ungültige Bild-URL."
                    completion(false, self.errorMessage)
                    return
                }
                
                // Bild-URL in Firestore speichern
                self.db.collection("families")
                    .document(familyCode)
                    .collection("folders")
                    .document(folderID)
                    .collection("images")
                    .addDocument(data: [
                        "imageURL": imageURL,
                        "uploadedAt": FieldValue.serverTimestamp()
                    ]) { error in
                        if let error = error {
                            self.errorMessage = "Fehler beim Speichern des Bildes in Firestore: \(error.localizedDescription)"
                            completion(false, self.errorMessage)
                            return
                        }
                        
                        completion(true, imageURL)
                    }
            }
        }
    }
    
    // Funktion zum Laden der Bilder für einen bestimmten Ordner
    func loadImagesForFolder(familyCode: String, folderID: String, completion: @escaping ([UIImage], String?) -> Void) {
        db.collection("families")
            .document(familyCode)
            .collection("folders")
            .document(folderID)
            .collection("images")
            .getDocuments { snapshot, error in
                if let error = error {
                    self.errorMessage = "Fehler beim Laden der Bilder: \(error.localizedDescription)"
                    completion([], self.errorMessage)
                    return
                }
                
                var images = [UIImage]()
                let dispatchGroup = DispatchGroup()
                
                // Lade jedes Bild asynchron
                for document in snapshot?.documents ?? [] {
                    if let imageURL = document.data()["imageURL"] as? String, let url = URL(string: imageURL) {
                        dispatchGroup.enter()
                        URLSession.shared.dataTask(with: url) { data, response, error in
                            if let error = error {
                                self.errorMessage = "Fehler beim Abrufen des Bildes: \(error.localizedDescription)"
                            } else if let data = data, let image = UIImage(data: data) {
                                images.append(image)
                            }
                            dispatchGroup.leave()
                        }.resume()
                    }
                }
                dispatchGroup.notify(queue: .main) {
                    completion(images, self.errorMessage)
                }
            }
    }
    
    // Funktion zum Löschen eines Ordners aus Firestore und Storage
    func deleteFolder(familyCode: String, folderID: String, completion: @escaping (Bool, String?) -> Void) {
        db.collection("families")
            .document(familyCode)
            .collection("folders")
            .document(folderID)
            .collection("images")
            .getDocuments { snapshot, error in
                if let error = error {
                    self.errorMessage = "Fehler beim Laden der Bilder für Löschung: \(error.localizedDescription)"
                    completion(false, self.errorMessage)
                    return
                }
                
                // Sammeln der Referenzen für alle Bilder im Ordner
                let imageRefs = snapshot?.documents.compactMap { document -> StorageReference? in
                    guard let imageURL = document.data()["imageURL"] as? String else { return nil }
                    return self.storage.child(imageURL)
                } ?? []
                
                // Löschen der Bilder aus Storage
                let deleteGroup = DispatchGroup()
                for imageRef in imageRefs {
                    deleteGroup.enter()
                    imageRef.delete { error in
                        if let error = error {
                            self.errorMessage = "Fehler beim Löschen des Bildes: \(error.localizedDescription)"
                            completion(false, self.errorMessage)
                        }
                        deleteGroup.leave()
                    }
                }
                
                // Löschen des Ordners aus Firestore, nachdem alle Bilder gelöscht wurden
                deleteGroup.notify(queue: .main) {
                    self.db.collection("families")
                        .document(familyCode)
                        .collection("folders")
                        .document(folderID)
                        .delete { error in
                            if let error = error {
                                self.errorMessage = "Fehler beim Löschen des Ordners: \(error.localizedDescription)"
                                completion(false, self.errorMessage)
                                return
                            }
                            
                            // Erfolgsnachricht anzeigen
                            self.successMessage = "Ordner erfolgreich gelöscht."
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                                self.successMessage = nil
                            }
                            
                            // Ordner aus der Liste entfernen
                            self.folders.removeAll { $0.id == folderID }
                            
                            // Ordner erfolgreich löschen, Callback aufrufen
                            completion(true, nil)
                        }
                }
            }
    }
}

