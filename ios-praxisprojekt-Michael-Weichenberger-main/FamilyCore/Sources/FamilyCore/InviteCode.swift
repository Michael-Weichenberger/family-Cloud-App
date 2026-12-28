import Foundation

/// Der Code, mit dem jemand einer Familie beitritt. Acht Zeichen aus einem Alphabet ohne
/// die leicht verwechselbaren Zeichen O, 0, I und 1: gut vorzulesen, schwer zu erraten
/// (32 hoch 8 Möglichkeiten).
public enum InviteCode {
    public static let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    public static let length = 8

    public static func generate<G: RandomNumberGenerator>(using generator: inout G) -> String {
        String((0..<length).map { _ in alphabet.randomElement(using: &generator) ?? "A" })
    }

    public static func generate() -> String {
        var generator = SystemRandomNumberGenerator()
        return generate(using: &generator)
    }

    /// Macht aus einer Eingabe wie "sunn-y234 " den gespeicherten Code "SUNNY234".
    public static func normalize(_ input: String) -> String {
        String(input.uppercased().filter { $0.isLetter || $0.isNumber })
    }

    public static func isValid(_ input: String) -> Bool {
        let code = normalize(input)
        return code.count == length && code.allSatisfy(alphabet.contains)
    }

    /// Zur Anzeige in zwei Vierergruppen: "SUNN-Y234".
    public static func formatted(_ code: String) -> String {
        let code = normalize(code)
        guard code.count == length else { return code }
        return code.prefix(4) + "-" + code.suffix(4)
    }
}

public enum Validation {
    public static func name(_ input: String) throws -> String {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 40 else { throw BackendError.invalidName }
        return name
    }

    public static func email(_ input: String) throws -> String {
        let email = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let parts = email.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, parts[1].contains("."),
              !parts[1].hasPrefix("."), !parts[1].hasSuffix("."), !email.contains(" ")
        else { throw BackendError.invalidEmail }
        return email
    }

    public static func password(_ input: String) throws -> String {
        guard input.count >= 8 else { throw BackendError.weakPassword }
        return input
    }
}
