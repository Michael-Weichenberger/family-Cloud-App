//
//  ImagePickerManager.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 19.11.24.
//

import SwiftUI
import UIKit
import PhotosUI

// Der `ImagePickerManager` dient zur Verwaltung der Bildauswahl aus der Galerie oder der Kamera.
class ImagePickerManager: NSObject {
    // Enum zur Unterscheidung der Bildquelle (Kamera oder Galerie).
    enum ImageSource {
        case camera
        case gallery
    }

    // Wrapper für `UIImagePickerController`, damit es in SwiftUI verwendet werden kann.
    struct ImagePicker: UIViewControllerRepresentable {
        var sourceType: UIImagePickerController.SourceType
        var didFinishPicking: ([UIImage]) -> Void

        // Coordinator zum Handhaben von UIImagePickerController-Delegaten.
        class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
            var parent: ImagePicker

            init(parent: ImagePicker) {
                self.parent = parent
            }

            // Wird aufgerufen, wenn ein Bild ausgewählt wurde.
            func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
                if let image = info[.originalImage] as? UIImage {
                    parent.didFinishPicking([image])
                }
                picker.dismiss(animated: true)
            }

            // Wird aufgerufen, wenn der Benutzer den Picker abbricht.
            func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
                picker.dismiss(animated: true)
            }
        }

        // Erstellt den Coordinator.
        func makeCoordinator() -> Coordinator {
            Coordinator(parent: self)
        }

        // Erstellt die `UIImagePickerController`-Instanz.
        func makeUIViewController(context: Context) -> UIImagePickerController {
            let picker = UIImagePickerController()
            picker.sourceType = sourceType
            picker.delegate = context.coordinator
            return picker
        }

        // Aktualisiert die `UIImagePickerController`-Instanz (in diesem Fall nicht erforderlich).
        func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    }

    // Wrapper für `PHPickerViewController`, um mehrere Bilder auszuwählen.
    struct PHPickerViewControllerRepresented: UIViewControllerRepresentable {
        var didFinishPicking: ([UIImage]) -> Void

        // Coordinator zum Handhaben von PHPickerViewController-Delegaten.
        func makeCoordinator() -> Coordinator {
            Coordinator(parent: self)
        }

        // Erstellt die `PHPickerViewController`-Instanz.
        func makeUIViewController(context: Context) -> PHPickerViewController {
            var config = PHPickerConfiguration()
            config.selectionLimit = 0
            config.filter = .images
            let picker = PHPickerViewController(configuration: config)
            picker.delegate = context.coordinator
            return picker
        }

        // Aktualisiert die `PHPickerViewController`-Instanz (in diesem Fall nicht erforderlich).
        func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

        // Coordinator zum Handhaben von Auswahl und Ergebnisverarbeitung.
        class Coordinator: NSObject, PHPickerViewControllerDelegate {
            var parent: PHPickerViewControllerRepresented

            init(parent: PHPickerViewControllerRepresented) {
                self.parent = parent
            }

            // Wird aufgerufen, wenn der Benutzer Bilder ausgewählt hat.
            func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
                var images: [UIImage] = []
                let dispatchGroup = DispatchGroup()

                // Lädt jedes ausgewählte Bild asynchron.
                for result in results {
                    if result.itemProvider.canLoadObject(ofClass: UIImage.self) {
                        dispatchGroup.enter()
                        result.itemProvider.loadObject(ofClass: UIImage.self) { object, _ in
                            if let image = object as? UIImage {
                                images.append(image)
                            }
                            dispatchGroup.leave()
                        }
                    }
                }

                // Callback, nachdem alle Bilder geladen wurden.
                dispatchGroup.notify(queue: .main) {
                    self.parent.didFinishPicking(images)
                }

                picker.dismiss(animated: true)
            }
        }
    }
}
