import SwiftUI
import UIKit

/// Farben, Schrift und Formen der App an einer Stelle.
/// Das Bild: Abendlicht im Wohnzimmer. Dunkles Beerenrot, weiches Licht in Rosé und Pfirsich, Flächen aus Glas.
enum Theme {
    static let night = Color(hex: 0x160B12)
    /// Feste Fläche für Blätter, die über einem Foto liegen.
    static let sheet = Color(hex: 0x24121C)
    static let text = Color(hex: 0xFBF4F1)
    static let textSoft = Color.white.opacity(0.68)
    /// Pfirsich, die helle Seite des Akzents. Gut lesbar auf dem dunklen Grund.
    static let accent = Color(hex: 0xFFC2A0)
    static let accentTop = Color(hex: 0xFFD3A8)
    static let accentBottom = Color(hex: 0xEE8C92)
    /// Schrift auf dem Akzentverlauf.
    static let onAccent = Color(hex: 0x2B1016)
    static let accentSoft = Color.white.opacity(0.10)
    static let surface = Color.white.opacity(0.08)
    static let line = Color.white.opacity(0.15)
    static let rose = Color(hex: 0xC2566A)
    static let plum = Color(hex: 0x7B4BA8)
    static let danger = Color(hex: 0xFF9A8F)
    /// Die Farben des App-Icons.
    static let brand = Color(hex: 0xA85A5E)
    static let cream = Color(hex: 0xFBF7F0)

    static let corner: CGFloat = 24
    static let fieldCorner: CGFloat = 18

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accentTop, accentBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Titel stehen in der runden Schrift, sehr fett.
    static func title(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .rounded).weight(.heavy)
    }

    /// Die Titel der Navigationsleiste bekommen dieselbe runde Schrift wie alle anderen Titel.
    @MainActor
    static func applyNavigationFonts() {
        let bar = UINavigationBar.appearance()
        let color = UIColor(red: 0.98, green: 0.96, blue: 0.95, alpha: 1)
        bar.largeTitleTextAttributes = [.font: uiTitle(.largeTitle), .foregroundColor: color]
        bar.titleTextAttributes = [.font: uiTitle(.headline), .foregroundColor: color]
    }

    private static func uiTitle(_ style: UIFont.TextStyle) -> UIFont {
        let base = UIFont.preferredFont(forTextStyle: style).fontDescriptor
        let rounded = base.withDesign(.rounded) ?? base
        let weighted = rounded.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.heavy]])
        return UIFont(descriptor: weighted, size: 0)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Der Hintergrund jeder Seite: dunkles Beerenrot mit drei weichen Lichtern.
struct Atmosphere: View {
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            ZStack {
                Theme.night
                // Weiche Lichtflecken als Verläufe statt Weichzeichner: gleiches Bild, kaum Rechenlast.
                glow(Theme.rose.opacity(0.52), radius: width * 0.95)
                    .offset(x: width * 0.36, y: -height * 0.42)
                glow(Theme.plum.opacity(0.32), radius: width * 0.85)
                    .offset(x: -width * 0.48, y: -height * 0.10)
                glow(Theme.accentTop.opacity(0.14), radius: width * 0.95)
                    .offset(x: -width * 0.25, y: height * 0.46)
            }
            .frame(width: width, height: height)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func glow(_ color: Color, radius: CGFloat) -> some View {
        RadialGradient(
            colors: [color, color.opacity(0.45), color.opacity(0)],
            center: .center, startRadius: 0, endRadius: radius
        )
        .frame(width: radius * 2, height: radius * 2)
    }
}

/// Eine Fläche aus Glas: oben etwas heller, mit feinem Lichtrand.
struct GlassShape: View {
    var radius: CGFloat = Theme.corner
    var strength: Double = 1

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(LinearGradient(
                colors: [.white.opacity(0.13 * strength), .white.opacity(0.05 * strength)],
                startPoint: .top, endPoint: .bottom
            ))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(LinearGradient(
                        colors: [.white.opacity(0.38), .white.opacity(0.07)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ), lineWidth: 1)
            }
    }
}

/// Der große Knopf für die Hauptaktion eines Bildschirms: Pille mit Verlauf von Pfirsich nach Rosé.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(Theme.onAccent)
            .background(Theme.accentGradient, in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(0.45), lineWidth: 1) }
            .shadow(color: Theme.accentBottom.opacity(isEnabled ? 0.40 : 0), radius: 18, y: 8)
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Der zweite Knopf: Pille aus Glas.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(.white.opacity(0.10), in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1) }
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension View {
    /// Legt die Lichtstimmung hinter eine Seite.
    func atmosphere() -> some View {
        background { Atmosphere() }
    }

    /// Ein Eingabefeld aus Glas.
    func fieldStyle() -> some View {
        padding(.horizontal, 18)
            .frame(minHeight: 56)
            .background(.white.opacity(0.07), in: .rect(cornerRadius: Theme.fieldCorner, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Theme.fieldCorner, style: .continuous).strokeBorder(Theme.line) }
    }

    /// Eine Glasfläche als Karte.
    func cardSurface(padding: CGFloat = 20, radius: CGFloat = Theme.corner, strength: Double = 1) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { GlassShape(radius: radius, strength: strength) }
    }
}

/// Ein großer Titel, das betonte Wort im Akzentverlauf.
struct PageTitle: View {
    let lead: String
    let accent: String

    init(_ lead: String, accent: String = "") {
        self.lead = lead
        self.accent = accent
    }

    var body: some View {
        (Text(lead).foregroundStyle(Theme.text) + Text(accent).foregroundStyle(Theme.accentGradient))
            .font(Theme.title())
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Umschalter mit zwei oder drei Möglichkeiten, als Pille aus Glas.
struct SegmentBar<Value: Hashable>: View {
    let options: [(value: Value, label: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button(option.label) {
                    withAnimation(.snappy(duration: 0.2)) { selection = option.value }
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isOn ? Theme.text : Theme.textSoft)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(.white.opacity(isOn ? 0.18 : 0), in: .capsule)
                .overlay { Capsule().strokeBorder(.white.opacity(isOn ? 0.30 : 0), lineWidth: 1) }
                .contentShape(.capsule)
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(4)
        .background(.white.opacity(0.06), in: .capsule)
        .overlay { Capsule().strokeBorder(Theme.line) }
    }
}

/// Drei aufgefächerte Fotos im Abendlicht. Reiner Schmuck.
struct PhotoStackArt: View {
    var body: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.50, geometry.size.height * 0.82)
            let height = width * 1.18
            ZStack {
                RadialGradient(
                    colors: [Theme.accentBottom.opacity(0.42), Theme.accentBottom.opacity(0)],
                    center: .center, startRadius: 0, endRadius: width * 0.95
                )
                .frame(width: width * 1.9, height: width * 1.9)
                .offset(y: height * 0.18)
                photo(width, height, sky: [Color(hex: 0x8E6BD1), Color(hex: 0xE58FB0)], hill: Color(hex: 0x4B2F7A))
                    .rotationEffect(.degrees(-14))
                    .offset(x: -width * 0.46, y: height * 0.06)
                photo(width, height, sky: [Color(hex: 0x5B8FD9), Color(hex: 0xA8D8F0)], hill: Color(hex: 0x2F6B5E))
                    .rotationEffect(.degrees(12))
                    .offset(x: width * 0.44, y: height * 0.04)
                photo(width, height, sky: [Color(hex: 0xFFB36B), Color(hex: 0xF27B86)], hill: Color(hex: 0x8A3550))
                    .rotationEffect(.degrees(-2))
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .accessibilityHidden(true)
    }

    /// Ein Abzug mit weißem Rand: Himmel, Sonne, zwei Hügel.
    private func photo(_ width: CGFloat, _ height: CGFloat, sky: [Color], hill: Color) -> some View {
        let inner = RoundedRectangle(cornerRadius: width * 0.05, style: .continuous)
        return RoundedRectangle(cornerRadius: width * 0.09, style: .continuous)
            .fill(LinearGradient(colors: [.white, Color(hex: 0xF1E7E4)], startPoint: .top, endPoint: .bottom))
            .frame(width: width, height: height)
            .overlay(alignment: .top) {
                ZStack {
                    LinearGradient(colors: sky, startPoint: .top, endPoint: .bottom)
                    Circle()
                        .fill(.white.opacity(0.85))
                        .frame(width: width * 0.2)
                        .offset(x: width * 0.16, y: -height * 0.12)
                    Ellipse()
                        .fill(hill.opacity(0.75))
                        .frame(width: width * 1.1, height: height * 0.5)
                        .offset(x: -width * 0.25, y: height * 0.36)
                    Ellipse()
                        .fill(hill)
                        .frame(width: width * 1.2, height: height * 0.5)
                        .offset(x: width * 0.3, y: height * 0.42)
                }
                .frame(width: width * 0.86, height: height * 0.74)
                .clipShape(inner)
                .padding(.top, width * 0.07)
            }
            .shadow(color: .black.opacity(0.45), radius: width * 0.10, y: width * 0.07)
    }
}

/// Eine Fehlermeldung, die auffällt, ohne zu schreien.
struct MessageRow: View {
    enum Kind { case error, notice }

    let text: String
    var kind: Kind = .error

    var body: some View {
        Label(text, systemImage: kind == .error ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
            .font(.subheadline)
            .foregroundStyle(kind == .error ? Theme.danger : Theme.accent)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier(kind == .error ? "message.error" : "message.notice")
    }
}
