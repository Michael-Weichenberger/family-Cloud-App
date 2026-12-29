import SwiftUI

/// Eine Rückfrage auf fester Fläche. Sie bleibt lesbar, auch wenn ein Foto dahinter liegt.
struct ConfirmSheet: View {
    let title: String
    let message: String
    let action: String
    let systemImage: String
    /// Wird vor dem Schließen aufgerufen, wenn die Aktion bestätigt wurde.
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 340

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(Theme.onAccent)
                .frame(width: 56, height: 56)
                .background(Theme.accentGradient, in: .circle)
                .accessibilityHidden(true)
            Text(title)
                .font(Theme.title(.title3))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.textSoft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(action) {
                onConfirm()
                dismiss()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 6)
            Button("Abbrechen") { dismiss() }
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(.horizontal, 24)
        .padding(.top, 30)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .presentationDetents([.height(height)])
        .presentationBackground(Theme.sheet)
        .presentationDragIndicator(.visible)
    }
}

#Preview {
    Color.black
        .sheet(isPresented: .constant(true)) {
            ConfirmSheet(title: "Foto melden?", message: "Die Meldung geht an den Betreiber.", action: "Als anstößig melden", systemImage: "flag") {}
        }
}
