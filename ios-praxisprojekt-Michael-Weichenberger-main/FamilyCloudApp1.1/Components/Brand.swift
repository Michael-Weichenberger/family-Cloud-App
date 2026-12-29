import SwiftUI

/// Das Zeichen der App, wie auf dem Icon: eine Wolke mit Bergen.
struct BrandMark: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(Theme.brand.gradient)
            Image(systemName: "cloud.fill")
                .font(.system(size: size * 0.58))
                .foregroundStyle(Theme.cream)
            Image(systemName: "mountain.2.fill")
                .font(.system(size: size * 0.22))
                .foregroundStyle(Theme.brand)
                .offset(y: size * 0.07)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.14), radius: 12, y: 6)
        .accessibilityHidden(true)
    }
}

/// Ein Kreis mit den Anfangsbuchstaben eines Mitglieds, höchstens zwei.
struct Avatar: View {
    let name: String

    var body: some View {
        Text(initials)
            .font(Theme.title(.footnote))
            .foregroundStyle(Theme.accent)
            .frame(width: 36, height: 36)
            .background(Theme.accentSoft, in: .circle)
            .accessibilityHidden(true)
    }
}

private extension Avatar {
    var initials: String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map { String($0).uppercased() }.joined()
    }
}

#Preview {
    VStack(spacing: 24) {
        BrandMark()
        Avatar(name: "Oma Helga")
    }
    .padding(40)
    .background(Theme.background)
}
