import Foundation

/// Alles, was die App vom Server braucht. Die echte App spricht darüber mit Firebase,
/// Demo-Modus und Tests mit einem Speicher im Arbeitsspeicher.
public protocol FamilyBackend: AnyObject, Sendable {
    // Konto
    func restoreSession() async throws -> UserAccount?
    func register(name: String, email: String, password: String) async throws -> UserAccount
    func signIn(email: String, password: String) async throws -> UserAccount
    func signInAsGuest(name: String) async throws -> UserAccount
    func sendPasswordReset(email: String) async throws
    func signOut() async throws
    func deleteAccount() async throws

    // Familie
    func createFamily(name: String) async throws -> Family
    func joinFamily(code: String) async throws -> Family
    func family(id: String) async throws -> Family
    func members(familyID: String) async throws -> [Member]

    // Alben
    func albums(familyID: String) async throws -> [Album]
    func createAlbum(familyID: String, name: String) async throws -> Album
    func renameAlbum(familyID: String, albumID: String, name: String) async throws
    func deleteAlbum(familyID: String, albumID: String) async throws

    // Fotos
    func photos(familyID: String, albumID: String) async throws -> [Photo]
    func addPhoto(familyID: String, albumID: String, upload: PhotoUpload) async throws -> Photo
    func deletePhoto(familyID: String, photo: Photo) async throws
    /// Meldet ein anstößiges Foto an den Betreiber.
    func reportPhoto(familyID: String, photo: Photo) async throws
    func imageData(path: String) async throws -> Data
}
