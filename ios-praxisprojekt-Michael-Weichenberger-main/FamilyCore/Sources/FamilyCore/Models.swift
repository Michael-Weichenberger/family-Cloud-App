import Foundation

public struct UserAccount: Equatable, Sendable {
    public let id: String
    public var name: String
    /// Gäste haben keine E-Mail-Adresse.
    public var email: String?
    public var isGuest: Bool
    public var familyID: String?

    public init(id: String, name: String, email: String?, isGuest: Bool, familyID: String?) {
        self.id = id
        self.name = name
        self.email = email
        self.isGuest = isGuest
        self.familyID = familyID
    }
}

public struct Family: Equatable, Sendable {
    public let id: String
    public var name: String
    public var inviteCode: String

    public init(id: String, name: String, inviteCode: String) {
        self.id = id
        self.name = name
        self.inviteCode = inviteCode
    }
}

public struct Member: Identifiable, Equatable, Sendable {
    public let id: String
    public var name: String
    public var isGuest: Bool
    public var joinedAt: Date

    public init(id: String, name: String, isGuest: Bool, joinedAt: Date) {
        self.id = id
        self.name = name
        self.isGuest = isGuest
        self.joinedAt = joinedAt
    }
}

public struct Album: Identifiable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var createdByName: String
    public var createdAt: Date
    public var photoCount: Int
    /// Vorschaubild des neuesten Fotos, falls das Album eines hat.
    public var coverThumbPath: String?

    public init(id: String, name: String, createdByName: String, createdAt: Date, photoCount: Int, coverThumbPath: String?) {
        self.id = id
        self.name = name
        self.createdByName = createdByName
        self.createdAt = createdAt
        self.photoCount = photoCount
        self.coverThumbPath = coverThumbPath
    }
}

public struct Photo: Identifiable, Hashable, Sendable {
    public let id: String
    public let albumID: String
    /// Speicherort des Bildes in voller Größe.
    public let path: String
    /// Speicherort des kleinen Vorschaubildes.
    public let thumbPath: String
    public let uploadedBy: String
    public let uploadedByName: String
    public let createdAt: Date

    public init(id: String, albumID: String, path: String, thumbPath: String, uploadedBy: String, uploadedByName: String, createdAt: Date) {
        self.id = id
        self.albumID = albumID
        self.path = path
        self.thumbPath = thumbPath
        self.uploadedBy = uploadedBy
        self.uploadedByName = uploadedByName
        self.createdAt = createdAt
    }
}

/// Ein Foto, fertig zum Hochladen: verkleinert und als JPEG, dazu das Vorschaubild.
public struct PhotoUpload: Sendable, Equatable {
    public let full: Data
    public let thumb: Data

    public init(full: Data, thumb: Data) {
        self.full = full
        self.thumb = thumb
    }
}

public enum BackendError: LocalizedError, Equatable {
    case invalidName
    case invalidEmail
    case weakPassword
    case emailInUse
    case wrongCredentials
    case inviteNotFound
    case notSignedIn
    case noFamily
    case alreadyInFamily
    case notFound
    case network
    case requiresRecentLogin
    case other(String)

    public var errorDescription: String? {
        switch self {
        case .invalidName: "Bitte gib einen Namen ein."
        case .invalidEmail: "Das ist keine gültige E-Mail-Adresse."
        case .weakPassword: "Das Passwort braucht mindestens 8 Zeichen."
        case .emailInUse: "Zu dieser E-Mail-Adresse gibt es schon ein Konto."
        case .wrongCredentials: "E-Mail-Adresse oder Passwort stimmen nicht."
        case .inviteNotFound: "Diesen Einladungscode gibt es nicht."
        case .notSignedIn: "Du bist nicht angemeldet."
        case .noFamily: "Du gehörst noch zu keiner Familie."
        case .alreadyInFamily: "Du gehörst schon zu einer Familie."
        case .notFound: "Das gibt es nicht mehr."
        case .network: "Keine Verbindung. Prüfe dein Internet und versuch es noch einmal."
        case .requiresRecentLogin: "Melde dich zur Sicherheit neu an und versuch es dann noch einmal."
        case .other(let message): message
        }
    }
}
