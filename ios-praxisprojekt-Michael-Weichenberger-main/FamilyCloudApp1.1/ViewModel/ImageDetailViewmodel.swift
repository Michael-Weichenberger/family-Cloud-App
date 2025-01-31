//
//  ImageDetailViewmodel.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 05.12.24.
//

import SwiftUI
import Combine

class ImageDetailViewModel: ObservableObject {
    @Published var quotes: [QuoteResponse] = []
    @Published var isLoading = false
    
    private let quoteAPIURL = "https://quoteslate.vercel.app/api/quotes/random"
    
    // Methode zum Laden der Zitate
    func loadQuotes() {
        isLoading = true
        guard let url = URL(string: quoteAPIURL) else {
            isLoading = false
            return
        }
        
        // API Request für ein zufälliges Zitat
        URLSession.shared.dataTask(with: url) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    print("Fehler beim Laden der Zitate: \(error.localizedDescription)")
                    return
                }
                
                if let data = data {
                    do {
                        let decodedResponse = try JSONDecoder().decode(QuoteResponse.self, from: data)
                        self.quotes = [decodedResponse]
                    } catch {
                        print("Fehler beim Dekodieren der Zitate: \(error.localizedDescription)")
                    }
                }
            }
        }
        .resume()
    }
}
