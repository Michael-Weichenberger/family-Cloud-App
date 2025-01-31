//
//  ImageModel.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 19.11.24.
//

import UIKit

// Die `ImageModel`-Struktur dient dazu, Bilder in der App darzustellen und zu verwalten.
struct ImageModel: Identifiable {
    var id = UUID()
    var image: UIImage
}

