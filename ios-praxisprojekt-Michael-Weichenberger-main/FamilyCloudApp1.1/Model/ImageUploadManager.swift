//
//  ImageUploadManager.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 11.11.24.
//

import FirebaseStorage
import UIKit

class ImageUploadManager {
    private var storage = Storage.storage().reference()

    // Funktion zum Hochladen von Bildern
    func uploadImage(image: UIImage, folderName: String, completion: @escaping (String?) -> Void) {
        // Bild in Data umwandeln
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            completion(nil)
            return
        }
        
        // Erstellen eines einzigartigen Dateinamens für das Bild
        let imagePath = "images/\(folderName)/\(UUID().uuidString).jpg"
        let imageRef = storage.child(imagePath)
        
        // Bild hochladen
        imageRef.putData(imageData, metadata: nil) { (metadata, error) in
            if let error = error {
                print("Fehler beim Hochladen des Bildes: \(error.localizedDescription)")
                completion(nil)
                return
            }

            // Bild-URL abrufen
            imageRef.downloadURL { (url, error) in
                if let error = error {
                    print("Fehler beim Abrufen der URL: \(error.localizedDescription)")
                    completion(nil)
                    return
                }

                // Erfolgreich - URL zurückgeben
                completion(url?.absoluteString)
            }
        }
    }
}
