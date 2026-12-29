import FamilyCore
import SwiftUI

/// Ein Foto in voller Größe. Wischen blättert, Zwicken oder Doppeltippen vergrößert.
struct PhotoViewer: View {
    let store: PhotosStore
    let start: Photo

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var currentID: String?
    @State private var asking: Question?
    /// Die bestätigte Rückfrage. Sie wird ausgeführt, sobald das Blatt zu ist.
    @State private var confirmed: Question?
    @State private var reported = false
    @State private var shareImage: Image?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView(selection: $currentID) {
                ForEach(store.photos) { photo in
                    ZoomableImage(path: photo.path)
                        .tag(Optional(photo.id))
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
        }
        .safeAreaInset(edge: .top) { topBar }
        .safeAreaInset(edge: .bottom) {
            if let photo = current {
                Text("Von \(photo.uploadedByName) · \(photo.createdAt.formatted(date: .long, time: .omitted))")
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(.black.opacity(0.45), in: .capsule)
                    .padding(.bottom, 12)
                    .accessibilityIdentifier("viewer.caption")
            }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $asking, onDismiss: runConfirmed) { question in
            Group {
                switch question {
                case .delete:
                    ConfirmSheet(title: "Foto löschen?", message: "Es verschwindet für die ganze Familie.",
                                 action: "Foto löschen", systemImage: "trash") { confirmed = .delete }
                case .report:
                    ConfirmSheet(title: "Foto melden?",
                                 message: "Die Meldung geht an den Betreiber und wird innerhalb von 24 Stunden geprüft. Jedes Mitglied kann das Foto auch sofort selbst löschen.",
                                 action: "Als anstößig melden", systemImage: "flag") { confirmed = .report }
                }
            }
            .preferredColorScheme(.dark)
        }
        .alert("Danke für die Meldung", isPresented: $reported) {
            Button("OK") {}
        } message: {
            Text("Wir prüfen das Foto innerhalb von 24 Stunden.")
        }
        .onAppear { if currentID == nil { currentID = start.id } }
        .task(id: currentID) { await loadShareImage() }
    }

    private var current: Photo? {
        store.photos.first { $0.id == currentID }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            Button("Schließen", systemImage: "xmark") { dismiss() }
                .modifier(BarButton())
                .accessibilityIdentifier("viewer.close")
            Spacer()
            if let shareImage {
                ShareLink(item: shareImage, preview: SharePreview("Foto aus der Family Cloud", image: shareImage)) {
                    Label("Teilen", systemImage: "square.and.arrow.up")
                }
                .modifier(BarButton())
            }
            Button("Melden", systemImage: "flag") { asking = .report }
                .modifier(BarButton())
                .accessibilityIdentifier("viewer.report")
            Button("Löschen", systemImage: "trash") { asking = .delete }
                .modifier(BarButton())
                .accessibilityIdentifier("viewer.delete")
        }
        .labelStyle(.iconOnly)
        .font(.body.weight(.medium))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
    }

    private func runConfirmed() {
        guard let question = confirmed else { return }
        confirmed = nil
        switch question {
        case .delete:
            deleteCurrent()
        case .report:
            Task { if let photo = current, await store.report(photo) { reported = true } }
        }
    }

    private func loadShareImage() async {
        shareImage = nil
        guard let photo = current, let data = try? await app.images.data(for: photo.path), let image = UIImage(data: data) else { return }
        shareImage = Image(uiImage: image)
    }

    /// Nach dem Löschen geht es zum Nachbarfoto; war es das letzte, schließt die Ansicht.
    private func deleteCurrent() {
        guard let photo = current, let index = store.photos.firstIndex(of: photo) else { return }
        let neighbour = store.photos.indices.contains(index + 1) ? store.photos[index + 1] : store.photos[..<index].last
        Task {
            await store.delete(photo)
            if let neighbour, store.photos.contains(neighbour) {
                currentID = neighbour.id
            } else {
                dismiss()
            }
        }
    }
}

private enum Question: String, Identifiable {
    case delete, report
    var id: String { rawValue }
}

/// Gibt den Symbolen der oberen Leiste eine Fläche, die ein Finger sicher trifft
/// und die auch über einem hellen Foto zu sehen ist.
private struct BarButton: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(width: 44, height: 44)
            .background(.black.opacity(0.45), in: .circle)
            .contentShape(.circle)
    }
}

private struct ZoomableImage: View {
    let path: String

    @State private var scale: CGFloat = 1
    @State private var settledScale: CGFloat = 1

    var body: some View {
        RemoteImage(path: path, contentMode: .fit, backdrop: .black)
            .scaleEffect(scale)
            .gesture(
                MagnifyGesture()
                    .onChanged { scale = min(max(settledScale * $0.magnification, 1), 4) }
                    .onEnded { _ in settledScale = scale }
            )
            .onTapGesture(count: 2) {
                withAnimation(.easeOut(duration: 0.2)) {
                    scale = scale > 1 ? 1 : 2.5
                    settledScale = scale
                }
            }
            .accessibilityLabel("Foto")
            .accessibilityAddTraits(.isImage)
    }
}
