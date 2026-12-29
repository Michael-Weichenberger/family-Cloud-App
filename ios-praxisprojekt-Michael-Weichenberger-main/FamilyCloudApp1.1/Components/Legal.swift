import Foundation

/// Verweise auf die rechtlichen Texte. Sie liegen im Repository und sind öffentlich abrufbar.
enum Legal {
    static let terms = URL(string: "https://github.com/Michael-Weichenberger/family-Cloud-App/blob/main/NUTZUNGSBEDINGUNGEN.md")!
    static let privacyPolicy = URL(string: "https://github.com/Michael-Weichenberger/family-Cloud-App/blob/main/DATENSCHUTZ.md")!
}
