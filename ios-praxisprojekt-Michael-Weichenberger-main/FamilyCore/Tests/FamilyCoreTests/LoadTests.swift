import XCTest
@testable import FamilyCore

/// Viele Familien auf einmal: 15 Familien, in jede werden 15 Leute eingeladen,
/// jeder Eingeladene lädt 10 Fotos hoch. Das Ganze dreimal hintereinander.
final class LoadTests: XCTestCase {
    private let familyCount = 15
    private let invitedPerFamily = 15
    private let photosPerPerson = 10

    func testVieleFamilienDreimal() async throws {
        let upload = try XCTUnwrap(DemoArt.photo(seed: 7, width: 96, height: 72))
        for round in 1...3 {
            try await runRound(round, upload: upload)
        }
    }

    private func runRound(_ round: Int, upload: PhotoUpload) async throws {
        let backend = DemoBackend()
        var families: [(family: Family, albumID: String, memberMail: String)] = []

        for f in 0..<familyCount {
            _ = try await backend.register(name: "Kunde \(f)", email: "kunde\(f)@example.com", password: "geheim123")
            let family = try await backend.createFamily(name: "Familie \(f)")
            let album = try await backend.createAlbum(familyID: family.id, name: "Album \(f)")
            try await backend.signOut()

            for m in 0..<invitedPerFamily {
                let mail = "gast\(f)-\(m)@example.com"
                _ = try await backend.register(name: "Gast \(f)-\(m)", email: mail, password: "geheim123")
                let joined = try await backend.joinFamily(code: family.inviteCode)
                XCTAssertEqual(joined.id, family.id)
                for _ in 0..<photosPerPerson {
                    _ = try await backend.addPhoto(familyID: family.id, albumID: album.id, upload: upload)
                }
                try await backend.signOut()
            }
            families.append((family, album.id, "gast\(f)-0@example.com"))
        }

        // Jeder Einladungscode ist einmalig.
        XCTAssertEqual(Set(families.map(\.family.inviteCode)).count, familyCount, "Runde \(round)")

        let photosPerFamily = invitedPerFamily * photosPerPerson
        let imageCount = await backend.storedImageCount
        XCTAssertEqual(imageCount, familyCount * photosPerFamily * 2, "Runde \(round)")

        for (index, entry) in families.enumerated() {
            _ = try await backend.signIn(email: entry.memberMail, password: "geheim123")

            // Die eigene Familie ist vollständig.
            let members = try await backend.members(familyID: entry.family.id)
            XCTAssertEqual(members.count, invitedPerFamily + 1, "Runde \(round)")
            let albums = try await backend.albums(familyID: entry.family.id)
            XCTAssertEqual(albums.map(\.photoCount), [photosPerFamily], "Runde \(round)")
            let photos = try await backend.photos(familyID: entry.family.id, albumID: entry.albumID)
            XCTAssertEqual(photos.count, photosPerFamily, "Runde \(round)")
            XCTAssertEqual(Set(photos.map(\.id)).count, photosPerFamily, "Runde \(round)")
            XCTAssertEqual(Set(photos.map(\.uploadedBy)).count, invitedPerFamily, "Runde \(round)")
            let own = try await backend.imageData(path: photos[0].thumbPath)
            XCTAssertEqual(own, upload.thumb)

            // Eine fremde Familie bleibt verschlossen: Mitglieder, Alben, Fotos und Bilddateien.
            let other = families[(index + 1) % familyCount]
            let otherPath = "families/\(other.family.id)/albums/\(other.albumID)/x.jpg"
            await assertDenied { _ = try await backend.members(familyID: other.family.id) }
            await assertDenied { _ = try await backend.albums(familyID: other.family.id) }
            await assertDenied { _ = try await backend.photos(familyID: other.family.id, albumID: other.albumID) }
            await assertDenied { _ = try await backend.addPhoto(familyID: other.family.id, albumID: other.albumID, upload: upload) }
            await assertDenied { _ = try await backend.imageData(path: otherPath) }

            try await backend.signOut()
        }
    }

    private func assertDenied(_ work: () async throws -> Void, file: StaticString = #filePath, line: UInt = #line) async {
        do {
            try await work()
            XCTFail("Zugriff auf eine fremde Familie war möglich", file: file, line: line)
        } catch {
            XCTAssertEqual(error as? BackendError, .noFamily, file: file, line: line)
        }
    }
}
