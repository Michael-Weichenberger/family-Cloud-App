//
//  Folder.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 05.11.24.
//

import Foundation
import FirebaseFirestore

// Die `Folder`-Struktur repräsentiert einen Ordner in der Family Cloud App.
struct Folder: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var addedBy: String
    var imageURL: String?
    var familyCode: String?

    // Initialisierer, um den familyCode zu setzen
    init(name: String, addedBy: String, imageURL: String? = nil, familyCode: String? = nil) {
        self.name = name
        self.addedBy = addedBy
        self.imageURL = imageURL
        self.familyCode = familyCode
    }

    // Codable-Konformität für Firestore
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case addedBy
        case imageURL
        case familyCode
    }
}
