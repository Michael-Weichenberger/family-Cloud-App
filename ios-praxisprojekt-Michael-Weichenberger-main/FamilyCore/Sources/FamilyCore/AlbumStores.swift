import Foundation
import Observation

/// Die Alben einer Familie.
@MainActor
@Observable
public final class AlbumsStore {
    public private(set) var albums: [Album] = []
    public private(set) var hasLoaded = false
    public private(set) var isLoading = false
    public var errorMessage: String?

    public let familyID: String
    private let backend: any FamilyBackend

    public init(backend: any FamilyBackend, familyID: String) {
        self.backend = backend
        self.familyID = familyID
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            albums = try await backend.albums(familyID: familyID)
            hasLoaded = true
            errorMessage = nil
        } catch {
            errorMessage = SessionStore.message(for: error)
        }
    }

    @discardableResult
    public func create(name: String) async -> Album? {
        do {
            let album = try await backend.createAlbum(familyID: familyID, name: try Validation.name(name))
            albums.insert(album, at: 0)
            return album
        } catch {
            errorMessage = SessionStore.message(for: error)
            return nil
        }
    }

    public func rename(_ album: Album, to name: String) async {
        do {
            let name = try Validation.name(name)
            try await backend.renameAlbum(familyID: familyID, albumID: album.id, name: name)
            if let index = albums.firstIndex(where: { $0.id == album.id }) { albums[index].name = name }
        } catch {
            errorMessage = SessionStore.message(for: error)
        }
    }

    public func delete(_ album: Album) async {
        do {
            try await backend.deleteAlbum(familyID: familyID, albumID: album.id)
            albums.removeAll { $0.id == album.id }
        } catch {
            errorMessage = SessionStore.message(for: error)
        }
    }
}

/// Die Fotos eines Albums samt Hochladen und Löschen.
@MainActor
@Observable
public final class PhotosStore {
    public struct UploadProgress: Equatable {
        public var done: Int
        public var total: Int
    }

    public private(set) var photos: [Photo] = []
    public private(set) var hasLoaded = false
    public private(set) var upload: UploadProgress?
    public var errorMessage: String?

    public let familyID: String
    public let albumID: String
    private let backend: any FamilyBackend
    private let images: ImageStore

    public init(backend: any FamilyBackend, images: ImageStore, familyID: String, albumID: String) {
        self.backend = backend
        self.images = images
        self.familyID = familyID
        self.albumID = albumID
    }

    public func load() async {
        do {
            photos = try await backend.photos(familyID: familyID, albumID: albumID)
            hasLoaded = true
            errorMessage = nil
        } catch {
            errorMessage = SessionStore.message(for: error)
        }
    }

    /// Lädt die Fotos nacheinander hoch. Scheitert eines, gehen die übrigen trotzdem weiter;
    /// am Ende steht, wie viele es nicht geschafft haben.
    public func add(_ uploads: [PhotoUpload]) async {
        guard !uploads.isEmpty, upload == nil else { return }
        upload = UploadProgress(done: 0, total: uploads.count)
        var failed = 0
        for item in uploads {
            do {
                let photo = try await backend.addPhoto(familyID: familyID, albumID: albumID, upload: item)
                await images.store(item.thumb, for: photo.thumbPath)
                await images.store(item.full, for: photo.path)
                photos.insert(photo, at: 0)
            } catch {
                failed += 1
            }
            upload?.done += 1
        }
        upload = nil
        if failed == 1 {
            errorMessage = "Ein Foto konnte nicht hochgeladen werden."
        } else if failed > 1 {
            errorMessage = "\(failed) Fotos konnten nicht hochgeladen werden."
        }
    }

    /// Meldet ein Foto an den Betreiber. Gibt zurück, ob die Meldung angekommen ist.
    @discardableResult
    public func report(_ photo: Photo) async -> Bool {
        do {
            try await backend.reportPhoto(familyID: familyID, photo: photo)
            return true
        } catch {
            errorMessage = SessionStore.message(for: error)
            return false
        }
    }

    public func delete(_ photo: Photo) async {
        do {
            try await backend.deletePhoto(familyID: familyID, photo: photo)
            photos.removeAll { $0.id == photo.id }
            await images.forget([photo.path, photo.thumbPath])
        } catch {
            errorMessage = SessionStore.message(for: error)
        }
    }
}
