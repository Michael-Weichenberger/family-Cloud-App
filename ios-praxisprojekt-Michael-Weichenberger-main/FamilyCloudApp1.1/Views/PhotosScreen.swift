import FamilyCore
import PhotosUI
import SwiftUI

/// Die Fotos eines Albums, mit Hochladen aus der Mediathek oder von der Kamera.
struct PhotosScreen: View {
    let familyID: String
    let album: Album

    @Environment(AppModel.self) private var app
    @State private var store: PhotosStore?
    @State private var picked: [PhotosPickerItem] = []
    @State private var showPicker = false
    @State private var showCamera = false
    @State private var viewing: Photo?
    @State private var isPreparing = false

    var body: some View {
        Group {
            if let store {
                content(store)
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .atmosphere()
        .navigationTitle(album.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Fotos hinzufügen", systemImage: "plus") {
                    Button("Aus der Mediathek", systemImage: "photo.on.rectangle") { showPicker = true }
                    if CameraPicker.isAvailable {
                        Button("Foto aufnehmen", systemImage: "camera") { showCamera = true }
                    }
                    if app.isDemo || WelcomeView.isUnderTest {
                        Button("Beispielfoto", systemImage: "sparkles") { addSample() }
                            .accessibilityIdentifier("photos.addSample")
                    }
                }
                .disabled(store?.upload != nil || isPreparing)
                .accessibilityIdentifier("photos.add")
            }
        }
        .photosPicker(isPresented: $showPicker, selection: $picked, maxSelectionCount: 30, matching: .images)
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            picked = []
            Task { await upload(items) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { data in
                Task { await upload([data]) }
            }
            .ignoresSafeArea()
        }
        .fullScreenCover(item: $viewing) { photo in
            if let store { PhotoViewer(store: store, start: photo) }
        }
        .task {
            if store == nil {
                let created = PhotosStore(backend: app.backend, images: app.images, familyID: familyID, albumID: album.id)
                store = created
                await created.load()
            }
        }
    }

    @ViewBuilder
    private func content(_ store: PhotosStore) -> some View {
        ScrollView {
            if let error = store.errorMessage {
                MessageRow(text: error).padding([.horizontal, .top], 16)
            }
            if store.photos.isEmpty, store.hasLoaded {
                ContentUnavailableView("Noch keine Fotos", systemImage: "photo.badge.plus",
                                       description: Text("Tippe oben auf das Plus, um die ersten hinzuzufügen."))
                    .padding(.top, 80)
            } else {
                Text(summary(store.photos.count))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSoft)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                    ForEach(store.photos) { photo in
                        Button {
                            viewing = photo
                        } label: {
                            Color.clear
                                .aspectRatio(1, contentMode: .fit)
                                .overlay { RemoteImage(path: photo.thumbPath) }
                                .clipShape(.rect(cornerRadius: 14, style: .continuous))
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Foto von \(photo.uploadedByName)")
                        .accessibilityIdentifier("photo.cell")
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 16)
            }
        }
        .refreshable { await store.load() }
        .overlay {
            if !store.hasLoaded, store.errorMessage == nil { ProgressView() }
        }
        .safeAreaInset(edge: .bottom) {
            if let progress = store.upload {
                UploadBar(text: "Lade Foto \(min(progress.done + 1, progress.total)) von \(progress.total) hoch",
                          value: Double(progress.done) / Double(max(progress.total, 1)))
            } else if isPreparing {
                UploadBar(text: "Bereite Fotos vor", value: nil)
            }
        }
        .animation(.easeOut(duration: 0.2), value: store.upload != nil || isPreparing)
    }

    private func summary(_ count: Int) -> String {
        let photos = count == 1 ? "1 Foto" : "\(count) Fotos"
        return album.createdByName.isEmpty ? photos : "\(photos) · angelegt von \(album.createdByName)"
    }

    /// Liest die gewählten Fotos, verkleinert sie abseits der Oberfläche und lädt sie hoch.
    private func upload(_ items: [PhotosPickerItem]) async {
        isPreparing = true
        var originals: [Data] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) { originals.append(data) }
        }
        await upload(originals, unreadable: items.count - originals.count)
    }

    private func upload(_ originals: [Data], unreadable: Int = 0) async {
        isPreparing = true
        let uploads = await Task.detached(priority: .userInitiated) {
            originals.compactMap(ImageScaler.prepare)
        }.value
        isPreparing = false
        await store?.add(uploads)
        let skipped = unreadable + originals.count - uploads.count
        if skipped > 0 {
            store?.errorMessage = skipped == 1 ? "Ein Foto konnte nicht gelesen werden." : "\(skipped) Fotos konnten nicht gelesen werden."
        }
    }

    private func addSample() {
        Task {
            if let photo = app.demoPhotos.randomElement() {
                await store?.add([photo])
                return
            }
            let seed = Int.random(in: 1...10_000)
            let upload = await Task.detached { DemoArt.photo(seed: seed) }.value
            if let upload { await store?.add([upload]) }
        }
    }
}

private struct UploadBar: View {
    let text: String
    let value: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.subheadline.weight(.medium))
            if let value { ProgressView(value: value).tint(Theme.accent) } else { ProgressView().frame(maxWidth: .infinity, alignment: .leading) }
        }
        .padding(16)
        .background(Theme.sheet, in: .rect(cornerRadius: Theme.corner, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Theme.corner, style: .continuous).strokeBorder(Theme.line) }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
