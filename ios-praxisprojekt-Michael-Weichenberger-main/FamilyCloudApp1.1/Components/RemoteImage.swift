import FamilyCore
import SwiftUI

/// Zeigt ein Bild aus dem Speicher der Familie. Solange es lädt, steht ein ruhiger Platzhalter da.
struct RemoteImage: View {
    let path: String?
    var contentMode: ContentMode = .fill
    /// Die Fläche hinter dem Bild, solange es lädt oder wenn es sie nicht ganz füllt.
    var backdrop: Color = Theme.accentSoft

    @Environment(AppModel.self) private var app
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        ZStack {
            backdrop
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .transition(.opacity)
            } else if failed || path == nil {
                Image(systemName: "photo")
                    .font(.title2)
                    .foregroundStyle(Theme.accent.opacity(0.6))
            }
        }
        .animation(.easeOut(duration: 0.2), value: image != nil)
        .task(id: path) {
            image = nil
            failed = false
            guard let path else { return }
            do {
                let data = try await app.images.data(for: path)
                image = UIImage(data: data)
                failed = image == nil
            } catch {
                failed = !Task.isCancelled
            }
        }
    }
}
