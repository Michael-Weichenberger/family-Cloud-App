//
//  AuthViewModel.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 05.11.24.
//

import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import Combine
import UIKit

class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var errorMessage: String? = nil
    @Published var user: User?
    @Published var isGuest = false
    @Published var folders: [Folder] = []
    @Published var images: [ImageModel] = []

    private let db = Firestore.firestore()
    private let storage = Storage.storage()

    // Registrierung eines neuen Benutzers mit E-Mail und Passwort
    func register(email: String, password: String, completion: @escaping (Bool) -> Void) {
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] result, error in
            guard let self = self else { return }

            if let error = error {
                self.handleError(error, defaultMessage: "Fehler bei der Registrierung")
                completion(false)
                return
            }

            guard let user = result?.user else { return }

            self.generateFamilyCode { familyCode in
                print("Familycode: \(familyCode)")
                self.saveUserToFirestore(userId: user.uid, familyCode: familyCode, email: email) { success in
                    if success {
                        let newUser = User(email: email, familyCode: familyCode, userID: user.uid)
                        self.user = newUser
                        print("User wurde Gesetzt Familycode: \(familyCode)")
                        self.isAuthenticated = true
                        completion(true)
                    } else {
                        self.errorMessage = "Fehler beim Speichern des Benutzers."
                        completion(false)
                    }
                }
            }
        }
    }

    // Anmeldung eines Benutzers mit E-Mail und Passwort
    func login(email: String, password: String, completion: @escaping (Bool) -> Void) {
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] result, error in
            guard let self = self else { return }

            if let error = error {
                self.handleError(error, defaultMessage: "Fehler bei der Anmeldung")
                completion(false)
                return
            }

            guard let user = result?.user else {
                self.errorMessage = "Benutzer konnte nicht gefunden werden."
                completion(false)
                return
            }

            self.getFamilyCodeForUser(userID: user.uid) { familyCode in
                if let familyCode = familyCode {
                    print("LoginFamilycode: \(familyCode)")
                    let loggedInUser = User(email: email, familyCode: familyCode, userID: user.uid)
                    self.user = loggedInUser
                    self.isAuthenticated = true
                    self.loadUserContent(familyCode: familyCode)
                    completion(true)
                } else {
                    self.errorMessage = "Familiencode konnte nicht gefunden werden. Bitte wenden Sie sich an den Support."
                    self.logout()
                    completion(false)
                }
            }
        }
    }

    // Login mit Familiencode (Gastmodus)
    func loginWithFamilyCode(familyCode: String, completion: @escaping (Bool) -> Void) {
        db.collection("families").document(familyCode).getDocument { snapshot, error in
            if let error = error {
                self.handleError(error, defaultMessage: "Fehler beim Familiencode-Login")
                completion(false)
                return
            }

            guard snapshot?.exists == true else {
                self.errorMessage = "Familiencode nicht gefunden."
                completion(false)
                return
            }

            self.loginAsGuest(familyCode: familyCode, completion: completion)
        }
    }

    // Gastanmeldung
    func loginAsGuest(familyCode: String, completion: @escaping (Bool) -> Void) {
        Auth.auth().signInAnonymously { [weak self] result, error in
            guard let self = self else { return }

            if let error = error {
                self.handleError(error, defaultMessage: "Fehler bei der Gast-Anmeldung")
                completion(false)
                return
            }

            guard let userID = result?.user.uid else {
                self.errorMessage = "Gast-Benutzer-ID konnte nicht erstellt werden."
                completion(false)
                return
            }

            // Gast-Benutzer zur Familie hinzufügen
            let userRef = self.db.collection("families").document(familyCode).collection("users").document(userID)
            let userData: [String: Any] = ["userID": userID, "email": "", "familyCode": familyCode, "isGuest": true]

            userRef.setData(userData) { error in
                if let error = error {
                    self.handleError(error, defaultMessage: "Fehler beim Hinzufügen des Gast-Benutzers")
                    completion(false)
                } else {
                    self.user = User(email: "", familyCode: familyCode, userID: userID)
                    self.isAuthenticated = true
                    self.isGuest = true
                    self.loadUserContent(familyCode: familyCode)
                    completion(true)
                }
            }
        }
    }

    // Familiencode erzeugen
    private func generateFamilyCode(completion: @escaping (String) -> Void) {
        func checkIfCodeExists(_ code: String) {
            db.collection("families").document(code).getDocument { snapshot, error in
                if snapshot?.exists == true {
                    checkIfCodeExists(UUID().uuidString.prefix(6).uppercased())
                } else {
                    completion(code)
                }
            }
        }
        checkIfCodeExists(UUID().uuidString.prefix(6).uppercased())
    }

    // Benutzer in Firestore speichern
    private func saveUserToFirestore(userId: String, familyCode: String, email: String, completion: @escaping (Bool) -> Void) {
        let familyRef = db.collection("families").document(familyCode)
        let userRef = familyRef.collection("users").document(userId)

        let familyData: [String: Any] = ["familyCode": familyCode]
        let userData: [String: Any] = ["email": email, "userID": userId, "familyCode": familyCode]

        let batch = db.batch()
        batch.setData(familyData, forDocument: familyRef, merge: true)
        batch.setData(userData, forDocument: userRef, merge: true)

        batch.commit { error in
            if let error = error {
                self.handleError(error, defaultMessage: "Fehler beim Speichern in Firestore")
                completion(false)
            } else {
                completion(true)
            }
        }
    }

    // Familiencode für Benutzer abrufen
    private func getFamilyCodeForUser(userID: String, completion: @escaping (String?) -> Void) {
        db.collection("families").getDocuments { snapshot, error in
            if let error = error {
                self.handleError(error, defaultMessage: "Fehler beim Abrufen der Familien")
                completion(nil)
                return
            }

            guard let documents = snapshot?.documents else {
                completion(nil)
                return
            }

            let group = DispatchGroup()
            var foundFamilyCode: String?

            for document in documents {
                let familyCode = document.documentID
                let userRef = document.reference.collection("users").document(userID)

                group.enter()
                userRef.getDocument { userSnapshot, _ in
                    if userSnapshot?.exists == true {
                        foundFamilyCode = familyCode
                    }
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                completion(foundFamilyCode)
            }
        }
    }

    // Inhalte für Benutzer laden
    private func loadUserContent(familyCode: String) {
        loadFolders(familyCode: familyCode)
        loadImages(familyCode: familyCode)
    }

    private func loadFolders(familyCode: String) {
        db.collection("families").document(familyCode).collection("folders").getDocuments { snapshot, error in
            if let error = error {
                self.handleError(error, defaultMessage: "Fehler beim Laden der Ordner")
                return
            }

            self.folders = snapshot?.documents.compactMap { doc in
                guard let name = doc["name"] as? String, let addedBy = doc["addedBy"] as? String else { return nil }
                return Folder(name: name, addedBy: addedBy)
            } ?? []
        }
    }
    // Bilder Laden
    private func loadImages(familyCode: String) {
        db.collection("families").document(familyCode).collection("images").getDocuments { snapshot, error in
            if let error = error {
                self.handleError(error, defaultMessage: "Fehler beim Laden der Bilder")
                return
            }

            guard let documents = snapshot?.documents else { return }

            let group = DispatchGroup()
            var loadedImages: [ImageModel] = []

            documents.forEach { doc in
                if let urlString = doc["url"] as? String, let url = URL(string: urlString) {
                    group.enter()
                    URLSession.shared.dataTask(with: url) { data, _, _ in
                        if let data = data, let image = UIImage(data: data) {
                            let imageModel = ImageModel(id: UUID(), image: image)
                            loadedImages.append(imageModel)
                        }
                        group.leave()
                    }.resume()
                }
            }

            group.notify(queue: .main) {
                self.images = loadedImages
            }
        }
    }

    private func handleError(_ error: Error?, defaultMessage: String) {
        self.errorMessage = error?.localizedDescription ?? defaultMessage
    }

    // Logout-Funktion
    func logout() {
        do {
            try Auth.auth().signOut()
            self.isAuthenticated = false
            self.isGuest = false
            self.user = nil
            self.folders = []
            self.images = []
        } catch {
            self.errorMessage = "Fehler beim Abmelden."
        }
    }
}
