//
//  QuoteResponse.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 24.11.24.
//

import Foundation

// Modell für die QuoteSlate API-Antwort
struct QuoteResponse: Codable {
    let quote: String
    let author: String 
}


