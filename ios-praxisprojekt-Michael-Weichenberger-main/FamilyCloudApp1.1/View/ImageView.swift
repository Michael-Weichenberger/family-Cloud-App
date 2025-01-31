//
//  ImageView.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 19.11.24.
//

import SwiftUI

struct ImageView: View {
    @StateObject private var viewModel = ImagePickerViewModel()
    @ObservedObject var folderViewModel: FolderViewModel
    @State private var selectedImage: UIImage?
    @State private var isImageDetailViewPresented = false
    @Environment(\.dismiss) private var dismiss

    var folderName: String
    var familyCode: String
    private let buttonColor = Color(red: 0.78, green: 0.67, blue: 0.67)
    @State private var isUploading = false

    var body: some View {
        ZStack {
            VStack {
                // Titel mit Plus-Button
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "chevron.left")
                                .foregroundColor(buttonColor)
                            Text("Zurück")
                                .foregroundColor(buttonColor)
                        }
                    }

                    Spacer()

                    Text("Bilder")
                        .font(.headline)
                        .foregroundColor(buttonColor)
                        .padding(.leading, -10)

                    Spacer()

                    Button(action: {
                        viewModel.openPickerAlert()
                    }) {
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

                // Ordnername
                Text("Ordner: \(folderName)")
                    .font(.subheadline)
                    .foregroundColor(buttonColor)
                    .padding(.top, 5)

                ScrollView {
                    if viewModel.selectedImages.isEmpty {
                        emptyStateView
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 20) {
                            ForEach(viewModel.selectedImages) { imageModel in
                                Button(action: {
                                    selectedImage = imageModel.image
                                    isImageDetailViewPresented = true
                                }) {
                                    Image(uiImage: imageModel.image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 150, height: 150)
                                        .clipped()
                                        .cornerRadius(10)
                                        .shadow(radius: 5)
                                }
                            }
                        }
                        .padding()
                    }
                }

                // Ladeindikator, wenn Bilder hochgeladen werden
                if isUploading {
                    ProgressView("Bilder werden hochgeladen...")
                        .progressViewStyle(CircularProgressViewStyle())
                        .padding()
                }

                // Fehlermeldung anzeigen, falls Fehler beim Hochladen auftreten
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .padding()
                }
            }

            // Bild-Picker-Alert und Image-Picker
            .sheet(isPresented: $viewModel.isImagePickerPresented) {
                if viewModel.isCamera {
                    ImagePickerManager.ImagePicker(sourceType: .camera) { images in
                        viewModel.handlePickedImages(images)
                        uploadImagesToFirebase(images)
                    }
                } else {
                    ImagePickerManager.PHPickerViewControllerRepresented { images in
                        viewModel.handlePickedImages(images)
                        uploadImagesToFirebase(images)
                    }
                }
            }
            .onAppear {
                folderViewModel.loadImagesForFolder(
                    familyCode: familyCode,
                    folderID: folderName
                ) { images, error in
                    if let error = error {
                        viewModel.errorMessage = error
                    } else {
                        viewModel.selectedImages = images.map { ImageModel(image: $0) }
                    }
                }
            }
            .onChange(of: selectedImage) { _ in
                isImageDetailViewPresented = selectedImage != nil
            }

            // ImageDetailView als Sheet präsentieren
            .sheet(isPresented: $isImageDetailViewPresented) {
                if let selectedImage = selectedImage {
                    ImageDetailView(image: selectedImage)
                }
            }

            if viewModel.showPickerAlert {
                Color.black.opacity(0.5)
                    .edgesIgnoringSafeArea(.all)
                    .onTapGesture {
                        viewModel.closePickerAlert()
                    }

                pickerAlertView
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var emptyStateView: some View {
        VStack {
            Image(systemName: "photo")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .foregroundColor(.gray)
            Text("Noch keine Bilder.")
                .foregroundColor(.gray)
                .font(.headline)
        }
        .padding()
    }

    private var pickerAlertView: some View {
        VStack(spacing: 16) {
            Button(action: {
                viewModel.openImagePicker(for: .camera)
                viewModel.closePickerAlert()
            }) {
                Text("Kamera")
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(buttonColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }

            Button(action: {
                viewModel.openImagePicker(for: .gallery)
                viewModel.closePickerAlert()
            }) {
                Text("Galerie")
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(buttonColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(15)
        .shadow(radius: 10)
        .frame(maxWidth: 300)
    }

    private func uploadImagesToFirebase(_ images: [UIImage]) {
        guard !images.isEmpty else { return }

        isUploading = true
        for image in images {
            folderViewModel.saveImageToFolder(familyCode: familyCode, folderID: folderName, image: image) { success, errorMessage in
                isUploading = false
                if success {
                    print("Bild erfolgreich hochgeladen und gespeichert!")
                    viewModel.errorMessage = nil
                } else {
                    print("Fehler beim Speichern des Bildes: \(errorMessage ?? "Unbekannter Fehler")")
                    viewModel.errorMessage = errorMessage
                }
            }
        }
    }
}

#Preview {
    ImageView(folderViewModel: FolderViewModel(), folderName: "Beispiel-Ordner", familyCode: "DeinFamilyCode")
}
