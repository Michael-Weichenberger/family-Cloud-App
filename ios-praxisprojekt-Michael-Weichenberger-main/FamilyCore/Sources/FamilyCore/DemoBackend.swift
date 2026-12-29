import Foundation

/// Ein Server im Arbeitsspeicher. Er verhält sich wie der echte: Konten, Familien,
/// Einladungscodes, Alben und Fotos. Beim Beenden der App ist alles wieder weg.
public actor DemoBackend: FamilyBackend {
    /// Der Einladungscode der Beispielfamilie.
    public static let sampleInviteCode = "SUNNY234"

    private struct Account {
        var user: UserAccount
        var password: String?
    }

    private struct FamilyRecord {
        var family: Family
        var members: [Member] = []
        var albums: [Album] = []
        var photos: [String: [Photo]] = [:]
    }

    private var accounts: [String: Account] = [:]
    private var families: [String: FamilyRecord] = [:]
    private var images: [String: Data] = [:]
    private var currentUserID: String?
    private var counter = 0
    private var clock: Date
    private let delay: Duration

    /// - Parameters:
    ///   - seeded: legt eine Beispielfamilie mit Alben und Fotos an.
    ///   - delay: künstliche Wartezeit je Aufruf, damit Ladezustände sichtbar sind.
    ///   - samplePhotos: Fotos für die Beispielfamilie. Reichen sie nicht, werden die übrigen gezeichnet.
    public init(seeded: Bool = false, delay: Duration = .zero, now: Date = Date(), samplePhotos: [PhotoUpload] = []) {
        self.delay = delay
        self.clock = now
        if seeded {
            let record = Self.sampleFamily(now: now, photos: samplePhotos)
            families[record.record.family.id] = record.record
            images = record.images
        }
    }

    // MARK: Konto

    public func restoreSession() async throws -> UserAccount? {
        try await pause()
        return currentUserID.flatMap { accounts[$0]?.user }
    }

    public func register(name: String, email: String, password: String) async throws -> UserAccount {
        try await pause()
        let name = try Validation.name(name)
        let email = try Validation.email(email)
        let password = try Validation.password(password)
        guard !accounts.values.contains(where: { $0.user.email == email }) else { throw BackendError.emailInUse }
        let user = UserAccount(id: nextID("user"), name: name, email: email, isGuest: false, familyID: nil)
        accounts[user.id] = Account(user: user, password: password)
        currentUserID = user.id
        return user
    }

    public func signIn(email: String, password: String) async throws -> UserAccount {
        try await pause()
        let email = try Validation.email(email)
        guard let account = accounts.values.first(where: { $0.user.email == email }), account.password == password else {
            throw BackendError.wrongCredentials
        }
        currentUserID = account.user.id
        return account.user
    }

    public func signInAsGuest(name: String) async throws -> UserAccount {
        try await pause()
        let user = UserAccount(id: nextID("guest"), name: try Validation.name(name), email: nil, isGuest: true, familyID: nil)
        accounts[user.id] = Account(user: user, password: nil)
        currentUserID = user.id
        return user
    }

    public func sendPasswordReset(email: String) async throws {
        try await pause()
        _ = try Validation.email(email)
    }

    public func signOut() async throws {
        try await pause()
        // Ein Gastkonto hat keine Anmeldedaten: Nach dem Abmelden ist es nicht mehr erreichbar.
        if let id = currentUserID, accounts[id]?.user.isGuest == true { removeAccount(id) }
        currentUserID = nil
    }

    public func deleteAccount() async throws {
        try await pause()
        removeAccount(try requireUser().id)
        currentUserID = nil
    }

    // MARK: Familie

    public func createFamily(name: String) async throws -> Family {
        try await pause()
        var user = try requireUser()
        guard user.familyID == nil else { throw BackendError.alreadyInFamily }
        var code = InviteCode.generate()
        while families.values.contains(where: { $0.family.inviteCode == code }) { code = InviteCode.generate() }
        let family = Family(id: nextID("family"), name: try Validation.name(name), inviteCode: code)
        families[family.id] = FamilyRecord(family: family, members: [member(for: user)])
        user.familyID = family.id
        accounts[user.id]?.user = user
        return family
    }

    public func joinFamily(code: String) async throws -> Family {
        try await pause()
        var user = try requireUser()
        guard user.familyID == nil else { throw BackendError.alreadyInFamily }
        let code = InviteCode.normalize(code)
        guard let record = families.values.first(where: { $0.family.inviteCode == code }) else { throw BackendError.inviteNotFound }
        families[record.family.id]?.members.append(member(for: user))
        user.familyID = record.family.id
        accounts[user.id]?.user = user
        return record.family
    }

    public func family(id: String) async throws -> Family {
        try await pause()
        return try requireFamily(id).family
    }

    public func members(familyID: String) async throws -> [Member] {
        try await pause()
        return try requireFamily(familyID).members.sorted { $0.joinedAt < $1.joinedAt }
    }

    // MARK: Alben

    public func albums(familyID: String) async throws -> [Album] {
        try await pause()
        return try requireFamily(familyID).albums.sorted { $0.createdAt > $1.createdAt }
    }

    public func createAlbum(familyID: String, name: String) async throws -> Album {
        try await pause()
        let user = try requireUser()
        _ = try requireFamily(familyID)
        let album = Album(id: nextID("album"), name: try Validation.name(name), createdByName: user.name,
                          createdAt: tick(), photoCount: 0, coverThumbPath: nil)
        families[familyID]?.albums.append(album)
        return album
    }

    public func renameAlbum(familyID: String, albumID: String, name: String) async throws {
        try await pause()
        let index = try albumIndex(familyID, albumID)
        families[familyID]?.albums[index].name = try Validation.name(name)
    }

    public func deleteAlbum(familyID: String, albumID: String) async throws {
        try await pause()
        let index = try albumIndex(familyID, albumID)
        for photo in families[familyID]?.photos[albumID] ?? [] {
            images[photo.path] = nil
            images[photo.thumbPath] = nil
        }
        families[familyID]?.photos[albumID] = nil
        families[familyID]?.albums.remove(at: index)
    }

    // MARK: Fotos

    public func photos(familyID: String, albumID: String) async throws -> [Photo] {
        try await pause()
        _ = try albumIndex(familyID, albumID)
        return (families[familyID]?.photos[albumID] ?? []).sorted { $0.createdAt > $1.createdAt }
    }

    public func addPhoto(familyID: String, albumID: String, upload: PhotoUpload) async throws -> Photo {
        try await pause()
        let user = try requireUser()
        let index = try albumIndex(familyID, albumID)
        let id = nextID("photo")
        let base = "families/\(familyID)/albums/\(albumID)/\(id)"
        let photo = Photo(id: id, albumID: albumID, path: base + ".jpg", thumbPath: base + "_thumb.jpg",
                          uploadedBy: user.id, uploadedByName: user.name, createdAt: tick())
        images[photo.path] = upload.full
        images[photo.thumbPath] = upload.thumb
        families[familyID]?.photos[albumID, default: []].append(photo)
        families[familyID]?.albums[index].photoCount += 1
        families[familyID]?.albums[index].coverThumbPath = photo.thumbPath
        return photo
    }

    public func deletePhoto(familyID: String, photo: Photo) async throws {
        try await pause()
        let index = try albumIndex(familyID, photo.albumID)
        guard var list = families[familyID]?.photos[photo.albumID], let position = list.firstIndex(where: { $0.id == photo.id }) else {
            throw BackendError.notFound
        }
        list.remove(at: position)
        families[familyID]?.photos[photo.albumID] = list
        images[photo.path] = nil
        images[photo.thumbPath] = nil
        families[familyID]?.albums[index].photoCount = list.count
        families[familyID]?.albums[index].coverThumbPath = list.max { $0.createdAt < $1.createdAt }?.thumbPath
    }

    public func imageData(path: String) async throws -> Data {
        try await pause()
        // Bilder liegen unter "families/<id>/…" und gehören nur den Mitgliedern dieser Familie.
        let parts = path.split(separator: "/")
        guard parts.count > 1, parts[0] == "families" else { throw BackendError.notFound }
        _ = try requireFamily(String(parts[1]))
        guard let data = images[path] else { throw BackendError.notFound }
        return data
    }

    /// Nur für Tests: wie viele Bilddateien gerade gespeichert sind.
    public var storedImageCount: Int { images.count }

    /// Die IDs der gemeldeten Fotos, in der Reihenfolge der Meldungen.
    public private(set) var reportedPhotoIDs: [String] = []

    public func reportPhoto(familyID: String, photo: Photo) async throws {
        try await pause()
        _ = try requireUser()
        guard families[familyID]?.photos[photo.albumID]?.contains(where: { $0.id == photo.id }) == true else { throw BackendError.notFound }
        reportedPhotoIDs.append(photo.id)
    }

    // MARK: Intern

    private func pause() async throws {
        if delay > .zero { try await Task.sleep(for: delay) }
    }

    private func nextID(_ prefix: String) -> String {
        counter += 1
        return "\(prefix)-\(counter)"
    }

    /// Jeder Eintrag bekommt einen eigenen, aufsteigenden Zeitpunkt, damit die Reihenfolge eindeutig ist.
    private func tick() -> Date {
        clock = clock.addingTimeInterval(1)
        return clock
    }

    private func requireUser() throws -> UserAccount {
        guard let id = currentUserID, let account = accounts[id] else { throw BackendError.notSignedIn }
        return account.user
    }

    /// Daten einer Familie bekommt nur, wer ihr angehört.
    private func requireFamily(_ id: String) throws -> FamilyRecord {
        let user = try requireUser()
        guard user.familyID == id, let record = families[id] else { throw BackendError.noFamily }
        return record
    }

    private func albumIndex(_ familyID: String, _ albumID: String) throws -> Int {
        guard let index = try requireFamily(familyID).albums.firstIndex(where: { $0.id == albumID }) else { throw BackendError.notFound }
        return index
    }

    private func member(for user: UserAccount) -> Member {
        Member(id: user.id, name: user.name, isGuest: user.isGuest, joinedAt: tick())
    }

    private func removeAccount(_ id: String) {
        if let familyID = accounts[id]?.user.familyID {
            families[familyID]?.members.removeAll { $0.id == id }
            // Ohne Mitglieder käme niemand mehr an die Familie heran: Sie geht samt Fotos mit.
            if let record = families[familyID], record.members.isEmpty {
                for photo in record.photos.values.joined() {
                    images[photo.path] = nil
                    images[photo.thumbPath] = nil
                }
                families[familyID] = nil
            }
        }
        accounts[id] = nil
    }

    private static func sampleFamily(now: Date, photos samplePhotos: [PhotoUpload]) -> (record: FamilyRecord, images: [String: Data]) {
        let familyID = "family-demo"
        var record = FamilyRecord(family: Family(id: familyID, name: "Familie Sonnenschein", inviteCode: sampleInviteCode))
        var images: [String: Data] = [:]
        let day: TimeInterval = 86_400
        record.members = [
            Member(id: "demo-oma", name: "Oma Helga", isGuest: false, joinedAt: now.addingTimeInterval(-90 * day)),
            Member(id: "demo-papa", name: "Thomas", isGuest: false, joinedAt: now.addingTimeInterval(-88 * day)),
        ]
        let albums: [(name: String, by: String, count: Int, age: Double)] = [
            ("Sommer am See", "Thomas", 6, 40), ("Omas 80. Geburtstag", "Oma Helga", 4, 20), ("Wandern im Herbst", "Thomas", 5, 6),
        ]
        var seed = 0
        for (number, entry) in albums.enumerated() {
            let albumID = "album-demo-\(number + 1)"
            let created = now.addingTimeInterval(-entry.age * day)
            var photos: [Photo] = []
            for position in 0..<entry.count {
                seed += 1
                guard let upload = samplePhotos.indices.contains(seed - 1) ? samplePhotos[seed - 1] : DemoArt.photo(seed: seed * 7 + number) else { continue }
                let base = "families/\(familyID)/albums/\(albumID)/photo-demo-\(seed)"
                let photo = Photo(id: "photo-demo-\(seed)", albumID: albumID, path: base + ".jpg", thumbPath: base + "_thumb.jpg",
                                  uploadedBy: entry.by == "Thomas" ? "demo-papa" : "demo-oma", uploadedByName: entry.by,
                                  createdAt: created.addingTimeInterval(Double(position) * 600))
                images[photo.path] = upload.full
                images[photo.thumbPath] = upload.thumb
                photos.append(photo)
            }
            record.photos[albumID] = photos
            record.albums.append(Album(id: albumID, name: entry.name, createdByName: entry.by, createdAt: created,
                                       photoCount: photos.count, coverThumbPath: photos.last?.thumbPath))
        }
        return (record, images)
    }
}
