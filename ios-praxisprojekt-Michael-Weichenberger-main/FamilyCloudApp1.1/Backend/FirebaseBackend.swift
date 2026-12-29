import FamilyCore
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import Foundation

/// Die Verbindung zu Firebase.
///
/// So liegen die Daten:
/// - `users/{uid}`: Name, E-Mail und die Familie des Nutzers. Damit ist nach dem Anmelden
///   ein einziger Lesezugriff nötig, um die Familie zu finden.
/// - `invites/{code}`: verweist auf die Familie. Wer den Code kennt, kann ihn nachschlagen;
///   auflisten lässt er sich nicht.
/// - `families/{id}` mit `members`, `albums` und darunter `photos`.
/// - Bilder im Storage unter `families/{id}/albums/{albumId}/`.
///
/// Wer was darf, regeln `firebase/firestore.rules` und `firebase/storage.rules`.
final class FirebaseBackend: FamilyBackend, @unchecked Sendable {
    private let db = Firestore.firestore()
    private let storage = Storage.storage().reference()
    private let auth = Auth.auth()

    // MARK: Konto

    func restoreSession() async throws -> UserAccount? {
        guard let user = auth.currentUser else { return nil }
        return try await mapped { try await self.account(for: user) }
    }

    func register(name: String, email: String, password: String) async throws -> UserAccount {
        try await mapped {
            let user = try await self.auth.createUser(withEmail: email, password: password).user
            let account = UserAccount(id: user.uid, name: name, email: email, isGuest: false, familyID: nil)
            try await self.userDocument(user.uid).setData(["name": name, "email": email, "isGuest": false])
            return account
        }
    }

    func signIn(email: String, password: String) async throws -> UserAccount {
        try await mapped {
            let user = try await self.auth.signIn(withEmail: email, password: password).user
            return try await self.account(for: user)
        }
    }

    func signInAsGuest(name: String) async throws -> UserAccount {
        try await mapped {
            let user = try await self.auth.signInAnonymously().user
            try await self.userDocument(user.uid).setData(["name": name, "isGuest": true])
            return UserAccount(id: user.uid, name: name, email: nil, isGuest: true, familyID: nil)
        }
    }

    func sendPasswordReset(email: String) async throws {
        try await mapped { try await self.auth.sendPasswordReset(withEmail: email) }
    }

    func signOut() async throws {
        try await mapped {
            // Ein Gastkonto ist nach dem Abmelden nicht mehr erreichbar. Es wird deshalb gleich entfernt.
            if let user = self.auth.currentUser, user.isAnonymous {
                try await self.removeData(of: user.uid)
                try await user.delete()
            } else {
                try self.auth.signOut()
            }
        }
    }

    func deleteAccount() async throws {
        try await mapped {
            guard let user = self.auth.currentUser else { throw BackendError.notSignedIn }
            // Firebase löscht ein Konto nur kurz nach der Anmeldung. Das wird vorab geprüft,
            // damit nicht die Daten weg sind, das Konto aber noch da ist.
            if !user.isAnonymous, let lastSignIn = user.metadata.lastSignInDate, Date().timeIntervalSince(lastSignIn) > 240 {
                throw BackendError.requiresRecentLogin
            }
            try await self.removeData(of: user.uid)
            try await user.delete()
        }
    }

    // MARK: Familie

    func createFamily(name: String) async throws -> Family {
        try await mapped {
            let account = try await self.currentAccount()
            guard account.familyID == nil else { throw BackendError.alreadyInFamily }
            var code = InviteCode.generate()
            while try await self.db.collection("invites").document(code).getDocument().exists {
                code = InviteCode.generate()
            }
            let familyRef = self.db.collection("families").document()
            let batch = self.db.batch()
            batch.setData(["name": name, "inviteCode": code, "createdBy": account.id, "createdAt": FieldValue.serverTimestamp()], forDocument: familyRef)
            batch.setData(["familyId": familyRef.documentID], forDocument: self.db.collection("invites").document(code))
            batch.setData(self.memberData(for: account, code: code), forDocument: familyRef.collection("members").document(account.id))
            batch.setData(["familyId": familyRef.documentID], forDocument: self.userDocument(account.id), merge: true)
            try await batch.commit()
            return Family(id: familyRef.documentID, name: name, inviteCode: code)
        }
    }

    func joinFamily(code: String) async throws -> Family {
        try await mapped {
            let account = try await self.currentAccount()
            guard account.familyID == nil else { throw BackendError.alreadyInFamily }
            let code = InviteCode.normalize(code)
            let invite = try await self.db.collection("invites").document(code).getDocument()
            guard let familyID = invite.data()?["familyId"] as? String else { throw BackendError.inviteNotFound }
            let familyRef = self.db.collection("families").document(familyID)
            let batch = self.db.batch()
            batch.setData(self.memberData(for: account, code: code), forDocument: familyRef.collection("members").document(account.id))
            batch.setData(["familyId": familyID], forDocument: self.userDocument(account.id), merge: true)
            try await batch.commit()
            return try await self.family(id: familyID)
        }
    }

    func family(id: String) async throws -> Family {
        try await mapped {
            let snapshot = try await self.db.collection("families").document(id).getDocument()
            guard let data = snapshot.data() else { throw BackendError.noFamily }
            return Family(id: id, name: data["name"] as? String ?? "", inviteCode: data["inviteCode"] as? String ?? "")
        }
    }

    func members(familyID: String) async throws -> [Member] {
        try await mapped {
            let snapshot = try await self.db.collection("families").document(familyID).collection("members")
                .order(by: "joinedAt").getDocuments()
            return snapshot.documents.map { document in
                let data = document.data()
                return Member(id: document.documentID, name: data["name"] as? String ?? "",
                              isGuest: data["isGuest"] as? Bool ?? false, joinedAt: Self.date(data["joinedAt"]))
            }
        }
    }

    // MARK: Alben

    func albums(familyID: String) async throws -> [Album] {
        try await mapped {
            let snapshot = try await self.albumCollection(familyID).order(by: "createdAt", descending: true).getDocuments()
            return snapshot.documents.map { Self.album(id: $0.documentID, data: $0.data()) }
        }
    }

    func createAlbum(familyID: String, name: String) async throws -> Album {
        try await mapped {
            let account = try await self.currentAccount()
            let ref = self.albumCollection(familyID).document()
            try await ref.setData([
                "name": name, "createdBy": account.id, "createdByName": account.name,
                "createdAt": FieldValue.serverTimestamp(), "photoCount": 0,
            ])
            return Album(id: ref.documentID, name: name, createdByName: account.name, createdAt: Date(), photoCount: 0, coverThumbPath: nil)
        }
    }

    func renameAlbum(familyID: String, albumID: String, name: String) async throws {
        try await mapped { try await self.albumCollection(familyID).document(albumID).updateData(["name": name]) }
    }

    func deleteAlbum(familyID: String, albumID: String) async throws {
        try await mapped {
            let albumRef = self.albumCollection(familyID).document(albumID)
            let photos = try await albumRef.collection("photos").getDocuments().documents
            // Erst die Bilddateien, dann die Einträge: So bleibt im Speicher nichts verwaist zurück.
            for document in photos {
                let data = document.data()
                for key in ["path", "thumbPath"] {
                    if let path = data[key] as? String { try await self.deleteFile(path) }
                }
            }
            // Firestore nimmt höchstens 500 Schreibvorgänge je Stapel an.
            for chunk in stride(from: 0, to: photos.count, by: 400).map({ Array(photos[$0..<min($0 + 400, photos.count)]) }) {
                let batch = self.db.batch()
                chunk.forEach { batch.deleteDocument($0.reference) }
                try await batch.commit()
            }
            try await albumRef.delete()
        }
    }

    // MARK: Fotos

    func photos(familyID: String, albumID: String) async throws -> [Photo] {
        try await mapped {
            let snapshot = try await self.albumCollection(familyID).document(albumID).collection("photos")
                .order(by: "createdAt", descending: true).getDocuments()
            return snapshot.documents.map { Self.photo(id: $0.documentID, albumID: albumID, data: $0.data()) }
        }
    }

    func addPhoto(familyID: String, albumID: String, upload: PhotoUpload) async throws -> Photo {
        try await mapped {
            let account = try await self.currentAccount()
            let albumRef = self.albumCollection(familyID).document(albumID)
            let photoRef = albumRef.collection("photos").document()
            let base = "families/\(familyID)/albums/\(albumID)/\(photoRef.documentID)"
            let photo = Photo(id: photoRef.documentID, albumID: albumID, path: base + ".jpg", thumbPath: base + "_thumb.jpg",
                              uploadedBy: account.id, uploadedByName: account.name, createdAt: Date())
            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"
            _ = try await self.storage.child(photo.path).putDataAsync(upload.full, metadata: metadata)
            _ = try await self.storage.child(photo.thumbPath).putDataAsync(upload.thumb, metadata: metadata)
            let batch = self.db.batch()
            batch.setData([
                "path": photo.path, "thumbPath": photo.thumbPath, "uploadedBy": account.id,
                "uploadedByName": account.name, "createdAt": FieldValue.serverTimestamp(),
            ], forDocument: photoRef)
            batch.updateData(["photoCount": FieldValue.increment(Int64(1)), "coverThumbPath": photo.thumbPath], forDocument: albumRef)
            try await batch.commit()
            return photo
        }
    }

    func reportPhoto(familyID: String, photo: Photo) async throws {
        try await mapped {
            guard let uid = self.auth.currentUser?.uid else { throw BackendError.notSignedIn }
            try await self.db.collection("reports").document().setData([
                "familyId": familyID, "albumId": photo.albumID, "photoId": photo.id, "path": photo.path,
                "uploadedBy": photo.uploadedBy, "reportedBy": uid, "createdAt": FieldValue.serverTimestamp(),
            ])
        }
    }

    func deletePhoto(familyID: String, photo: Photo) async throws {
        try await mapped {
            let albumRef = self.albumCollection(familyID).document(photo.albumID)
            try await self.deleteFile(photo.path)
            try await self.deleteFile(photo.thumbPath)
            try await albumRef.collection("photos").document(photo.id).delete()
            // Das Titelbild des Albums ist immer das neueste verbliebene Foto.
            let newest = try await albumRef.collection("photos").order(by: "createdAt", descending: true).limit(to: 1).getDocuments()
            let cover: Any = newest.documents.first?.data()["thumbPath"] as? String ?? FieldValue.delete()
            try await albumRef.updateData(["photoCount": FieldValue.increment(Int64(-1)), "coverThumbPath": cover])
        }
    }

    func imageData(path: String) async throws -> Data {
        try await mapped { try await self.storage.child(path).data(maxSize: 12 * 1024 * 1024) }
    }

    // MARK: Intern

    private func userDocument(_ uid: String) -> DocumentReference {
        db.collection("users").document(uid)
    }

    private func albumCollection(_ familyID: String) -> CollectionReference {
        db.collection("families").document(familyID).collection("albums")
    }

    private func currentAccount() async throws -> UserAccount {
        guard let user = auth.currentUser else { throw BackendError.notSignedIn }
        return try await account(for: user)
    }

    private func account(for user: FirebaseAuth.User) async throws -> UserAccount {
        let data = try await userDocument(user.uid).getDocument().data() ?? [:]
        return UserAccount(id: user.uid, name: data["name"] as? String ?? user.email ?? "Gast", email: user.email,
                           isGuest: user.isAnonymous, familyID: data["familyId"] as? String)
    }

    private func memberData(for account: UserAccount, code: String) -> [String: Any] {
        // Der Code steht im Eintrag, damit die Regeln prüfen können, dass der Beitritt berechtigt ist.
        ["name": account.name, "isGuest": account.isGuest, "inviteCode": code, "joinedAt": FieldValue.serverTimestamp()]
    }

    /// Entfernt Mitgliedschaft und Nutzerdokument. Die Fotos bleiben der Familie erhalten.
    private func removeData(of uid: String) async throws {
        let userRef = userDocument(uid)
        if let familyID = try await userRef.getDocument().data()?["familyId"] as? String {
            let familyRef = db.collection("families").document(familyID)
            let members = try await familyRef.collection("members").getDocuments().documents
            // Geht das letzte Mitglied, käme niemand mehr an die Familie heran: Alben, Fotos,
            // Einladungscode und die Familie selbst gehen mit. Der eigene Eintrag kommt zuletzt,
            // weil die Regeln das Löschen nur Mitgliedern erlauben.
            if members.contains(where: { $0.documentID == uid }), members.count == 1 {
                for album in try await albumCollection(familyID).getDocuments().documents {
                    try await deleteAlbum(familyID: familyID, albumID: album.documentID)
                }
                if let code = try await familyRef.getDocument().data()?["inviteCode"] as? String {
                    try await db.collection("invites").document(code).delete()
                }
                try await familyRef.delete()
            }
            try await familyRef.collection("members").document(uid).delete()
        }
        try await userRef.delete()
    }

    /// Löscht eine Datei. Ist sie schon weg, gilt das als erledigt.
    private func deleteFile(_ path: String) async throws {
        do {
            try await storage.child(path).delete()
        } catch let error as NSError where error.domain == StorageErrorDomain && error.code == StorageErrorCode.objectNotFound.rawValue {
            return
        }
    }

    private static func date(_ value: Any?) -> Date {
        (value as? Timestamp)?.dateValue() ?? Date()
    }

    private static func album(id: String, data: [String: Any]) -> Album {
        Album(id: id, name: data["name"] as? String ?? "", createdByName: data["createdByName"] as? String ?? "",
              createdAt: date(data["createdAt"]), photoCount: max(0, data["photoCount"] as? Int ?? 0),
              coverThumbPath: data["coverThumbPath"] as? String)
    }

    private static func photo(id: String, albumID: String, data: [String: Any]) -> Photo {
        Photo(id: id, albumID: albumID, path: data["path"] as? String ?? "", thumbPath: data["thumbPath"] as? String ?? "",
              uploadedBy: data["uploadedBy"] as? String ?? "", uploadedByName: data["uploadedByName"] as? String ?? "",
              createdAt: date(data["createdAt"]))
    }

    /// Führt einen Aufruf aus und übersetzt Firebase-Fehler in Meldungen, die die App anzeigen kann.
    private func mapped<T>(_ work: @escaping () async throws -> T) async throws -> T {
        do {
            return try await work()
        } catch let error as BackendError {
            throw error
        } catch {
            throw Self.translate(error as NSError)
        }
    }

    private static func translate(_ error: NSError) -> BackendError {
        if error.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: error.code) {
            switch code {
            case .emailAlreadyInUse: return .emailInUse
            case .invalidEmail: return .invalidEmail
            case .weakPassword: return .weakPassword
            case .wrongPassword, .userNotFound, .invalidCredential: return .wrongCredentials
            case .networkError: return .network
            case .requiresRecentLogin: return .requiresRecentLogin
            default: break
            }
        }
        if error.domain == FirestoreErrorDomain {
            switch FirestoreErrorCode.Code(rawValue: error.code) {
            case .unavailable, .deadlineExceeded: return .network
            case .notFound: return .notFound
            case .permissionDenied: return .noFamily
            default: break
            }
        }
        if error.domain == StorageErrorDomain, error.code == StorageErrorCode.objectNotFound.rawValue { return .notFound }
        if error.domain == NSURLErrorDomain { return .network }
        return .other("Das hat nicht geklappt. Versuch es noch einmal.")
    }
}
