import SwiftUI
import UIKit

/// Farben und Schrift der App. Jede Farbe hat eine helle und eine dunkle Fassung.
enum Theme {
    /// Kühles, helles Weiß wie ein Himmel im Hellen, neutrales Blauschwarz im Dunklen.
    static let background = dynamic(light: 0xF4F6FA, dark: 0x0E1116)
    /// Flächen, die sich vom Hintergrund abheben: Karten und Eingabefelder.
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x181C24)
    /// Altrosa, die Farbe des App-Icons, kräftig genug für Text und Knöpfe.
    static let accent = dynamic(light: 0xA85A5E, dark: 0xF0A9AB)
    static let onAccent = dynamic(light: 0xFFFFFF, dark: 0x2A1418)
    static let accentSoft = dynamic(light: 0xF7E6E8, dark: 0x33252A)
    static let line = dynamic(light: 0xE2E6ED, dark: 0x2A303B)
    /// Die Farben des App-Icons, in beiden Modi gleich.
    static let brand = dynamic(light: 0xA85A5E, dark: 0xA85A5E)
    static let cream = dynamic(light: 0xFBF7F0, dark: 0xFBF7F0)

    static let corner: CGFloat = 22
    static let fieldCorner: CGFloat = 14

    /// Titel stehen in der runden Schrift, fett. Sie wirkt freundlich und ist gut lesbar.
    static func title(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .rounded).weight(.bold)
    }

    /// Die Titel der Navigationsleiste bekommen dieselbe runde Schrift wie alle anderen Titel.
    @MainActor
    static func applyNavigationFonts() {
        let bar = UINavigationBar.appearance()
        bar.largeTitleTextAttributes = [.font: uiTitle(.largeTitle)]
        bar.titleTextAttributes = [.font: uiTitle(.headline)]
    }

    private static func uiTitle(_ style: UIFont.TextStyle) -> UIFont {
        let base = UIFont.preferredFont(forTextStyle: style).fontDescriptor
        let rounded = base.withDesign(.rounded) ?? base
        let weighted = rounded.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.bold]])
        return UIFont(descriptor: weighted, size: 0)
    }

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// Der große Knopf für die Hauptaktion eines Bildschirms.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(Theme.onAccent)
            .background(Theme.accent, in: .rect(cornerRadius: Theme.fieldCorner))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    /// Ein Eingabefeld im Stil der App.
    func fieldStyle() -> some View {
        padding(.horizontal, 16)
            .frame(minHeight: 50)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.fieldCorner))
            .overlay { RoundedRectangle(cornerRadius: Theme.fieldCorner).strokeBorder(Theme.line) }
    }
}

/// Eine Fehlermeldung, die auffällt, ohne zu schreien.
struct MessageRow: View {
    enum Kind { case error, notice }

    let text: String
    var kind: Kind = .error

    var body: some View {
        Label(text, systemImage: kind == .error ? "exclamationmark.circle" : "checkmark.circle")
            .font(.subheadline)
            .foregroundStyle(kind == .error ? Color.red : Theme.accent)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier(kind == .error ? "message.error" : "message.notice")
    }
}
