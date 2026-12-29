import Foundation
import Observation

/// Wer angemeldet ist und zu welcher Familie er gehört. Die Oberfläche zeigt je nach
/// Zustand Anmeldung, Familienwahl oder die Alben.
@MainActor
@Observable
public final class SessionStore {
    public enum State: Equatable {
        case loading
        case signedOut
        case needsFamily(UserAccount)
        case ready(UserAccount, Family)
    }

    public private(set) var state: State = .loading
    public private(set) var members: [Member] = []
    public private(set) var isBusy = false
    public var errorMessage: String?
    /// Kurze Bestätigung, zum Beispiel nach dem Versand der Passwort-Mail.
    public var notice: String?

    public let backend: any FamilyBackend

    public init(backend: any FamilyBackend) {
        self.backend = backend
    }

    public var user: UserAccount? {
        switch state {
        case .needsFamily(let user), .ready(let user, _): user
        default: nil
        }
    }

    public var family: Family? {
        if case .ready(_, let family) = state { family } else { nil }
    }

    /// Beim Start: Ist noch jemand angemeldet, geht es direkt weiter.
    public func start() async {
        do {
            if let user = try await backend.restoreSession() {
                try await enter(user)
            } else {
                state = .signedOut
            }
        } catch {
            state = .signedOut
            errorMessage = Self.message(for: error)
        }
    }

    @discardableResult
    public func register(name: String, email: String, password: String) async -> Bool {
        await run {
            let name = try Validation.name(name)
            let email = try Validation.email(email)
            let password = try Validation.password(password)
            try await self.enter(try await self.backend.register(name: name, email: email, password: password))
        }
    }

    @discardableResult
    public func signIn(email: String, password: String) async -> Bool {
        await run {
            let email = try Validation.email(email)
            try await self.enter(try await self.backend.signIn(email: email, password: password))
        }
    }

    /// Gäste treten ohne Konto bei. Stimmt der Code nicht, bleibt kein halbes Gastkonto zurück.
    @discardableResult
    public func joinAsGuest(name: String, code: String) async -> Bool {
        await run {
            let name = try Validation.name(name)
            guard InviteCode.isValid(code) else { throw BackendError.inviteNotFound }
            var user = try await self.backend.signInAsGuest(name: name)
            do {
                let family = try await self.backend.joinFamily(code: code)
                user.familyID = family.id
                self.state = .ready(user, family)
            } catch {
                try? await self.backend.deleteAccount()
                throw error
            }
        }
    }

    @discardableResult
    public func createFamily(name: String) async -> Bool {
        await run {
            guard case .needsFamily(var user) = self.state else { throw BackendError.notSignedIn }
            let family = try await self.backend.createFamily(name: try Validation.name(name))
            user.familyID = family.id
            self.state = .ready(user, family)
        }
    }

    @discardableResult
    public func joinFamily(code: String) async -> Bool {
        await run {
            guard case .needsFamily(var user) = self.state else { throw BackendError.notSignedIn }
            guard InviteCode.isValid(code) else { throw BackendError.inviteNotFound }
            let family = try await self.backend.joinFamily(code: code)
            user.familyID = family.id
            self.state = .ready(user, family)
        }
    }

    @discardableResult
    public func sendPasswordReset(email: String) async -> Bool {
        await run {
            let email = try Validation.email(email)
            try await self.backend.sendPasswordReset(email: email)
            self.notice = "Wir haben dir eine E-Mail zum Zurücksetzen geschickt."
        }
    }

    public func loadMembers() async {
        guard let family else { return }
        do {
            members = try await backend.members(familyID: family.id)
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    @discardableResult
    public func signOut() async -> Bool {
        await run {
            try await self.backend.signOut()
            self.reset()
        }
    }

    @discardableResult
    public func deleteAccount() async -> Bool {
        await run {
            try await self.backend.deleteAccount()
            self.reset()
        }
    }

    private func enter(_ user: UserAccount) async throws {
        if let familyID = user.familyID {
            state = .ready(user, try await backend.family(id: familyID))
        } else {
            state = .needsFamily(user)
        }
    }

    private func reset() {
        members = []
        state = .signedOut
    }

    private func run(_ work: @escaping @MainActor () async throws -> Void) async -> Bool {
        guard !isBusy else { return false }
        isBusy = true
        errorMessage = nil
        notice = nil
        defer { isBusy = false }
        do {
            try await work()
            return true
        } catch {
            errorMessage = Self.message(for: error)
            return false
        }
    }

    static func message(for error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? "Das hat nicht geklappt. Versuch es noch einmal."
    }
}
