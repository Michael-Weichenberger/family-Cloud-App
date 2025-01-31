//
//  ImagePickerViewModel.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 19.11.24.
//

import SwiftUI

// ViewModel für das Image Picker, das die Auswahl von Bildern verwaltet.
class ImagePickerViewModel: ObservableObject {
    @Published var selectedImages: [ImageModel] = []
    @Published var showPickerAlert: Bool = false
    @Published var isImagePickerPresented: Bool = false
    @Published var isCamera: Bool = false
    @Published var errorMessage: String?
    
    // Öffnet den Picker-Alert, um dem Benutzer eine Auswahl zu bieten.
    func openPickerAlert() {
        showPickerAlert = true
    }

    // Schließt den Picker-Alert.
    func closePickerAlert() {
        showPickerAlert = false
    }

    // Öffnet den Image Picker basierend auf der ausgewählten Quelle (Kamera oder Galerie).
    func openImagePicker(for source: ImagePickerSource) {
        isImagePickerPresented = true
        isCamera = (source == .camera)
    }

    // Verarbeitet die vom Image Picker ausgewählten Bilder.
    func handlePickedImages(_ images: [UIImage]) {
       
        selectedImages.append(contentsOf: images.map { ImageModel(image: $0) })
    }
}

// Enum für die möglichen Quellen des Image Pickers (Kamera oder Galerie).
enum ImagePickerSource {
    case camera
    case gallery
}
