import XCTest
@testable import FamilyCore

final class InviteCodeTests: XCTestCase {
    func testGenerierterCodeIstGueltig() {
        for _ in 0..<200 {
            let code = InviteCode.generate()
            XCTAssertEqual(code.count, 8)
            XCTAssertTrue(InviteCode.isValid(code), code)
            XCTAssertFalse(code.contains(where: { "O0I1".contains($0) }), code)
        }
    }

    func testEingabeWirdBereinigt() {
        XCTAssertEqual(InviteCode.normalize(" sunn-y234 "), "SUNNY234")
        XCTAssertTrue(InviteCode.isValid("sunn y234"))
        XCTAssertEqual(InviteCode.formatted("sunny234"), "SUNN-Y234")
    }

    func testFalscheCodesWerdenAbgelehnt() {
        XCTAssertFalse(InviteCode.isValid("ABC"))
        XCTAssertFalse(InviteCode.isValid("ABCDEFG0"))
        XCTAssertFalse(InviteCode.isValid("ABCDEFGHJ"))
    }

    func testEingabenPruefen() {
        XCTAssertEqual(try Validation.email("  Anna@Example.com "), "anna@example.com")
        XCTAssertThrowsError(try Validation.email("anna@example"))
        XCTAssertThrowsError(try Validation.email("anna example@x.de"))
        XCTAssertThrowsError(try Validation.password("kurz"))
        XCTAssertThrowsError(try Validation.name("   "))
        XCTAssertEqual(try Validation.name("  Anna "), "Anna")
    }
}

final class DemoBackendTests: XCTestCase {
    private func upload(_ seed: Int = 1) throws -> PhotoUpload {
        try XCTUnwrap(DemoArt.photo(seed: seed, width: 400, height: 300))
    }

    func testRegistrierenUndAnmelden() async throws {
        let backend = DemoBackend()
        let user = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        XCTAssertNil(user.familyID)
        try await backend.signOut()
        let restored = try await backend.restoreSession()
        XCTAssertNil(restored)
        let again = try await backend.signIn(email: "ANNA@example.com", password: "geheim123")
        XCTAssertEqual(again.id, user.id)
    }

    func testDoppelteEMailUndFalschesPasswort() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        await XCTAssertThrows(BackendError.emailInUse) { _ = try await backend.register(name: "B", email: "anna@example.com", password: "geheim123") }
        await XCTAssertThrows(BackendError.wrongCredentials) { _ = try await backend.signIn(email: "anna@example.com", password: "falsch123") }
    }

    func testFamilieGruendenUndBeitreten() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        XCTAssertTrue(InviteCode.isValid(family.inviteCode))
        await XCTAssertThrows(BackendError.alreadyInFamily) { _ = try await backend.createFamily(name: "Zweite") }
        try await backend.signOut()

        _ = try await backend.register(name: "Ben", email: "ben@example.com", password: "geheim123")
        await XCTAssertThrows(BackendError.inviteNotFound) { _ = try await backend.joinFamily(code: "ZZZZZZZZ") }
        let joined = try await backend.joinFamily(code: InviteCode.formatted(family.inviteCode).lowercased())
        XCTAssertEqual(joined.id, family.id)
        let members = try await backend.members(familyID: family.id)
        XCTAssertEqual(members.map(\.name), ["Anna", "Ben"])
    }

    func testFremdeFamilieBleibtVerschlossen() async throws {
        let backend = DemoBackend(seeded: true)
        _ = try await backend.register(name: "Fremd", email: "fremd@example.com", password: "geheim123")
        await XCTAssertThrows(BackendError.noFamily) { _ = try await backend.albums(familyID: "family-demo") }
    }

    func testAlbenAnlegenUmbenennenLoeschen() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        let first = try await backend.createAlbum(familyID: family.id, name: "Taufe")
        let second = try await backend.createAlbum(familyID: family.id, name: "Taufe")
        XCTAssertNotEqual(first.id, second.id, "gleiche Namen sind zwei Alben")
        try await backend.renameAlbum(familyID: family.id, albumID: second.id, name: "Geburtstag")
        var albums = try await backend.albums(familyID: family.id)
        XCTAssertEqual(albums.map(\.name), ["Geburtstag", "Taufe"], "neueste zuerst")
        try await backend.deleteAlbum(familyID: family.id, albumID: first.id)
        albums = try await backend.albums(familyID: family.id)
        XCTAssertEqual(albums.map(\.id), [second.id])
    }

    func testFotosGehoerenZuGenauEinemAlbum() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        let one = try await backend.createAlbum(familyID: family.id, name: "Urlaub")
        let two = try await backend.createAlbum(familyID: family.id, name: "Urlaub")
        let photo = try await backend.addPhoto(familyID: family.id, albumID: one.id, upload: try upload())
        let inOne = try await backend.photos(familyID: family.id, albumID: one.id)
        let inTwo = try await backend.photos(familyID: family.id, albumID: two.id)
        XCTAssertEqual(inOne.map(\.id), [photo.id])
        XCTAssertTrue(inTwo.isEmpty)
        let albums = try await backend.albums(familyID: family.id)
        XCTAssertEqual(albums.first { $0.id == one.id }?.photoCount, 1)
        XCTAssertEqual(albums.first { $0.id == one.id }?.coverThumbPath, photo.thumbPath)
    }

    func testFotoLoeschenRaeumtBilddatenAuf() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        let album = try await backend.createAlbum(familyID: family.id, name: "Urlaub")
        let first = try await backend.addPhoto(familyID: family.id, albumID: album.id, upload: try upload(1))
        let second = try await backend.addPhoto(familyID: family.id, albumID: album.id, upload: try upload(2))
        var stored = await backend.storedImageCount
        XCTAssertEqual(stored, 4)
        try await backend.deletePhoto(familyID: family.id, photo: second)
        stored = await backend.storedImageCount
        XCTAssertEqual(stored, 2)
        let albums = try await backend.albums(familyID: family.id)
        XCTAssertEqual(albums.first?.photoCount, 1)
        XCTAssertEqual(albums.first?.coverThumbPath, first.thumbPath)
        await XCTAssertThrows(BackendError.notFound) { _ = try await backend.imageData(path: second.path) }
    }

    func testFotoMeldenErreichtDenBetreiber() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        let album = try await backend.createAlbum(familyID: family.id, name: "Urlaub")
        let photo = try await backend.addPhoto(familyID: family.id, albumID: album.id, upload: try upload(1))
        var reports = await backend.reportedPhotoIDs
        XCTAssertEqual(reports, [], "Gegenprobe: Vorher gibt es keine Meldung")
        try await backend.reportPhoto(familyID: family.id, photo: photo)
        reports = await backend.reportedPhotoIDs
        XCTAssertEqual(reports, [photo.id])
        try await backend.deletePhoto(familyID: family.id, photo: photo)
        await XCTAssertThrows(BackendError.notFound) { try await backend.reportPhoto(familyID: family.id, photo: photo) }
    }

    func testAlbumLoeschenNimmtAlleFotosMit() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        let album = try await backend.createAlbum(familyID: family.id, name: "Urlaub")
        for seed in 1...3 { _ = try await backend.addPhoto(familyID: family.id, albumID: album.id, upload: try upload(seed)) }
        try await backend.deleteAlbum(familyID: family.id, albumID: album.id)
        let stored = await backend.storedImageCount
        XCTAssertEqual(stored, 0, "im Speicher bleibt nichts liegen")
    }

    func testKontoLoeschenEntferntMitglied() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        try await backend.signOut()
        _ = try await backend.register(name: "Ben", email: "ben@example.com", password: "geheim123")
        _ = try await backend.joinFamily(code: family.inviteCode)
        try await backend.deleteAccount()
        await XCTAssertThrows(BackendError.wrongCredentials) { _ = try await backend.signIn(email: "ben@example.com", password: "geheim123") }
        _ = try await backend.signIn(email: "anna@example.com", password: "geheim123")
        let members = try await backend.members(familyID: family.id)
        XCTAssertEqual(members.map(\.name), ["Anna"])
    }

    func testLetztesMitgliedNimmtFamilieMit() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        let album = try await backend.createAlbum(familyID: family.id, name: "Urlaub")
        for seed in 1...2 { _ = try await backend.addPhoto(familyID: family.id, albumID: album.id, upload: try upload(seed)) }
        var stored = await backend.storedImageCount
        XCTAssertEqual(stored, 4, "Gegenprobe: Die Fotos liegen vorher im Speicher")
        try await backend.deleteAccount()
        stored = await backend.storedImageCount
        XCTAssertEqual(stored, 0, "die Fotos der Familie sind weg")
        _ = try await backend.register(name: "Ben", email: "ben@example.com", password: "geheim123")
        await XCTAssertThrows(BackendError.inviteNotFound) { _ = try await backend.joinFamily(code: family.inviteCode) }
    }

    func testLetzterGastNimmtFamilieMit() async throws {
        let backend = DemoBackend()
        _ = try await backend.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let family = try await backend.createFamily(name: "Meier")
        try await backend.signOut()
        _ = try await backend.signInAsGuest(name: "Gast")
        _ = try await backend.joinFamily(code: family.inviteCode)
        _ = try await backend.signIn(email: "anna@example.com", password: "geheim123")
        try await backend.deleteAccount()
        // Der Gast ist noch Mitglied: Die Familie bleibt.
        _ = try await backend.signInAsGuest(name: "Zweiter")
        _ = try await backend.joinFamily(code: family.inviteCode)
        try await backend.signOut()
        _ = try await backend.signInAsGuest(name: "Dritter")
        _ = try await backend.joinFamily(code: family.inviteCode)
        try await backend.signOut()
        // Der erste Gast hat sich nie abgemeldet, er hält die Familie weiter.
        _ = try await backend.signInAsGuest(name: "Vierter")
        let again = try await backend.joinFamily(code: family.inviteCode)
        XCTAssertEqual(again.id, family.id)
    }

    func testBeispielfamilieHatAlbenUndFotos() async throws {
        let backend = DemoBackend(seeded: true)
        _ = try await backend.signInAsGuest(name: "Gast")
        let family = try await backend.joinFamily(code: DemoBackend.sampleInviteCode)
        let albums = try await backend.albums(familyID: family.id)
        XCTAssertEqual(albums.count, 3)
        for album in albums {
            let photos = try await backend.photos(familyID: family.id, albumID: album.id)
            XCTAssertEqual(photos.count, album.photoCount)
            XCTAssertFalse(photos.isEmpty)
        }
    }
}

@MainActor
final class StoreTests: XCTestCase {
    func testStartOhneSitzungFuehrtZurAnmeldung() async {
        let session = SessionStore(backend: DemoBackend())
        XCTAssertEqual(session.state, .loading)
        await session.start()
        XCTAssertEqual(session.state, .signedOut)
    }

    func testRegistrierenGruendenAbmeldenAnmelden() async {
        let backend = DemoBackend()
        let session = SessionStore(backend: backend)
        await session.start()
        let registered = await session.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        XCTAssertTrue(registered)
        guard case .needsFamily = session.state else { return XCTFail("\(session.state)") }
        let created = await session.createFamily(name: "Meier")
        XCTAssertTrue(created)
        XCTAssertEqual(session.family?.name, "Meier")
        await session.signOut()
        XCTAssertEqual(session.state, .signedOut)
        let signedIn = await session.signIn(email: "anna@example.com", password: "geheim123")
        XCTAssertTrue(signedIn)
        XCTAssertEqual(session.family?.name, "Meier", "nach dem Anmelden ist die Familie sofort da")
    }

    func testSitzungWirdWiederhergestellt() async {
        let backend = DemoBackend()
        let first = SessionStore(backend: backend)
        await first.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        await first.createFamily(name: "Meier")
        let second = SessionStore(backend: backend)
        await second.start()
        XCTAssertEqual(second.family?.name, "Meier")
        XCTAssertEqual(second.user?.name, "Anna")
    }

    func testFehlerWerdenAlsTextGemeldet() async {
        let session = SessionStore(backend: DemoBackend())
        let weak = await session.register(name: "Anna", email: "anna@example.com", password: "kurz")
        XCTAssertFalse(weak)
        XCTAssertEqual(session.errorMessage, BackendError.weakPassword.errorDescription)
        let wrong = await session.signIn(email: "niemand@example.com", password: "geheim123")
        XCTAssertFalse(wrong)
        XCTAssertEqual(session.errorMessage, BackendError.wrongCredentials.errorDescription)
        XCTAssertEqual(session.state, .loading, "ein Fehlversuch ändert den Zustand nicht")
    }

    func testGastMitFalschemCodeHinterlaesstKeinKonto() async throws {
        let backend = DemoBackend(seeded: true)
        let session = SessionStore(backend: backend)
        await session.start()
        let wrong = await session.joinAsGuest(name: "Gast", code: "ZZZZZZZZ")
        XCTAssertFalse(wrong)
        let restored = try await backend.restoreSession()
        XCTAssertNil(restored)
        let right = await session.joinAsGuest(name: "Gast", code: "sunn-y234")
        XCTAssertTrue(right)
        XCTAssertEqual(session.family?.name, "Familie Sonnenschein")
        XCTAssertEqual(session.user?.isGuest, true)
        await session.loadMembers()
        XCTAssertEqual(session.members.last?.name, "Gast")
    }

    func testAlbenUndFotosImStore() async throws {
        let backend = DemoBackend()
        let session = SessionStore(backend: backend)
        await session.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        await session.createFamily(name: "Meier")
        let familyID = try XCTUnwrap(session.family?.id)

        let albums = AlbumsStore(backend: backend, familyID: familyID)
        await albums.load()
        XCTAssertTrue(albums.hasLoaded)
        XCTAssertTrue(albums.albums.isEmpty)
        let created = await albums.create(name: "Urlaub")
        let album = try XCTUnwrap(created)
        let invalid = await albums.create(name: "  ")
        XCTAssertNil(invalid)
        XCTAssertEqual(albums.errorMessage, BackendError.invalidName.errorDescription)
        await albums.rename(album, to: "Urlaub 2026")
        XCTAssertEqual(albums.albums.map(\.name), ["Urlaub 2026"])

        let photos = PhotosStore(backend: backend, images: ImageStore(backend: backend), familyID: familyID, albumID: album.id)
        let uploads = try (1...3).map { try XCTUnwrap(DemoArt.photo(seed: $0, width: 320, height: 240)) }
        await photos.add(uploads)
        XCTAssertNil(photos.upload)
        XCTAssertEqual(photos.photos.count, 3)
        await photos.delete(photos.photos[0])
        XCTAssertEqual(photos.photos.count, 2)

        let reloaded = PhotosStore(backend: backend, images: ImageStore(backend: backend), familyID: familyID, albumID: album.id)
        await reloaded.load()
        XCTAssertEqual(reloaded.photos.map(\.id), photos.photos.map(\.id), "Reihenfolge ist fest: neueste zuerst")

        await albums.delete(album)
        XCTAssertTrue(albums.albums.isEmpty)
        let stored = await backend.storedImageCount
        XCTAssertEqual(stored, 0)
    }

    func testKontoLoeschenMeldetAb() async {
        let session = SessionStore(backend: DemoBackend())
        await session.register(name: "Anna", email: "anna@example.com", password: "geheim123")
        let deleted = await session.deleteAccount()
        XCTAssertTrue(deleted)
        XCTAssertEqual(session.state, .signedOut)
        let again = await session.signIn(email: "anna@example.com", password: "geheim123")
        XCTAssertFalse(again)
    }
}

final class ImageTests: XCTestCase {
    func testFotosWerdenVerkleinert() throws {
        let image = try XCTUnwrap(DemoArt.landscape(seed: 3, width: 3000, height: 2000))
        let original = try XCTUnwrap(ImageScaler.encode(image, quality: 0.9))
        let upload = try XCTUnwrap(ImageScaler.prepare(original))
        let full = try XCTUnwrap(ImageScaler.pixelSize(of: upload.full))
        let thumb = try XCTUnwrap(ImageScaler.pixelSize(of: upload.thumb))
        XCTAssertEqual(max(full.width, full.height), 2048)
        XCTAssertEqual(max(thumb.width, thumb.height), 480)
        XCTAssertLessThan(upload.thumb.count, upload.full.count)
        XCTAssertNil(ImageScaler.prepare(Data("kein Bild".utf8)))
    }

    func testBilderWerdenNurEinmalGeladen() async throws {
        let backend = CountingBackend()
        let store = ImageStore(backend: backend)
        async let first = store.data(for: "a.jpg")
        async let second = store.data(for: "a.jpg")
        let results = try await [first, second]
        XCTAssertEqual(results[0], results[1])
        _ = try await store.data(for: "a.jpg")
        let calls = await backend.calls
        XCTAssertEqual(calls, 1)
        await store.forget(["a.jpg"])
        _ = try await store.data(for: "a.jpg")
        let after = await backend.calls
        XCTAssertEqual(after, 2)
    }
}

/// Zählt, wie oft Bilddaten geholt werden. Alles andere wird in diesen Tests nicht gebraucht.
private actor CountingBackend: FamilyBackend {
    var calls = 0
    func imageData(path: String) async throws -> Data {
        calls += 1
        try await Task.sleep(for: .milliseconds(30))
        return Data(path.utf8)
    }
    func restoreSession() async throws -> UserAccount? { nil }
    func register(name: String, email: String, password: String) async throws -> UserAccount { throw BackendError.notSignedIn }
    func signIn(email: String, password: String) async throws -> UserAccount { throw BackendError.notSignedIn }
    func signInAsGuest(name: String) async throws -> UserAccount { throw BackendError.notSignedIn }
    func sendPasswordReset(email: String) async throws {}
    func signOut() async throws {}
    func deleteAccount() async throws {}
    func createFamily(name: String) async throws -> Family { throw BackendError.notSignedIn }
    func joinFamily(code: String) async throws -> Family { throw BackendError.notSignedIn }
    func family(id: String) async throws -> Family { throw BackendError.notSignedIn }
    func members(familyID: String) async throws -> [Member] { [] }
    func albums(familyID: String) async throws -> [Album] { [] }
    func createAlbum(familyID: String, name: String) async throws -> Album { throw BackendError.notSignedIn }
    func renameAlbum(familyID: String, albumID: String, name: String) async throws {}
    func deleteAlbum(familyID: String, albumID: String) async throws {}
    func photos(familyID: String, albumID: String) async throws -> [Photo] { [] }
    func addPhoto(familyID: String, albumID: String, upload: PhotoUpload) async throws -> Photo { throw BackendError.notSignedIn }
    func deletePhoto(familyID: String, photo: Photo) async throws {}
    func reportPhoto(familyID: String, photo: Photo) async throws {}
}

func XCTAssertThrows(_ expected: BackendError, file: StaticString = #filePath, line: UInt = #line, _ work: () async throws -> Void) async {
    do {
        try await work()
        XCTFail("kein Fehler, erwartet: \(expected)", file: file, line: line)
    } catch let error as BackendError {
        XCTAssertEqual(error, expected, file: file, line: line)
    } catch {
        XCTFail("anderer Fehler: \(error)", file: file, line: line)
    }
}
