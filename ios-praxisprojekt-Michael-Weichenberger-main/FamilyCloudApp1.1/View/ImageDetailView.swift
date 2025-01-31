//
//  ImageDetailView.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 24.11.24.
//

import SwiftUI

struct ImageDetailView: View {
    var image: UIImage
    @StateObject private var viewModel = ImageDetailViewModel()
    private let buttonColor = Color(red: 0.78, green: 0.67, blue: 0.67)

    var body: some View {
        VStack {
            // Bild in größerer Ansicht mit Tap-Geste
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .cornerRadius(10)
                .shadow(radius: 10)
                .padding()

            // Zitate anzeigen
            if viewModel.isLoading {
                ProgressView("Lade Zitate...")
                    .progressViewStyle(CircularProgressViewStyle())
                    .foregroundColor(buttonColor)
            } else {
                if viewModel.quotes.isEmpty {
                    Text("Keine Zitate verfügbar.")
                        .foregroundColor(.gray)
                } else {
                    VStack(alignment: .leading) {
                        ForEach(viewModel.quotes, id: \.quote) { quote in
                            Text("“\(quote.quote)”")
                                .font(.body)
                                .foregroundColor(buttonColor)
                                .padding(.vertical, 5)
                            Text("- \(quote.author)")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                    .padding()
                }
            }

            Spacer()
        }
        .navigationTitle("Bild Detail")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.loadQuotes()
        }
    }
}
