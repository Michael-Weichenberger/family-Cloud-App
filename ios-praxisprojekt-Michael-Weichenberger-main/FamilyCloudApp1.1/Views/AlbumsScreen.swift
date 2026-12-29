import FamilyCore
import SwiftUI

/// Die Alben der Familie als Raster.
struct AlbumsScreen: View {
    let family: Family

    @Environment(AppModel.self) private var app
    @State private var store: AlbumsStore?
    @State private var showSettings = false
    @State private var showNewAlbum = false
    @State private var newName = ""
    @State private var renaming: Album?
    @State private var renameText = ""
    @State private var deleting: Album?

    var body: some View {
        NavigationStack {
            Group {
                if let store {
                    content(store)
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .atmosphere()
            .navigationTitle(family.name)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Einstellungen", systemImage: "gearshape") { showSettings = true }
                        .accessibilityIdentifier("albums.settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Neues Album", systemImage: "plus") {
                        newName = ""
                        showNewAlbum = true
                    }
                    .accessibilityIdentifier("albums.add")
                }
            }
            .navigationDestination(for: Album.self) { album in
                PhotosScreen(familyID: family.id, album: album)
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showNewAlbum) {
                NameSheet(title: "Neues Album", placeholder: "Name, zum Beispiel Taufe", action: "Anlegen", text: $newName) {
                    Task { await store?.create(name: newName) }
                }
            }
            .sheet(item: $renaming) { album in
                NameSheet(title: "Album umbenennen", placeholder: "Name", action: "Sichern", text: $renameText) {
                    Task { await store?.rename(album, to: renameText) }
                }
            }
            .confirmationDialog(deleteTitle, isPresented: deletingBinding, titleVisibility: .visible) {
                Button("Album löschen", role: .destructive) {
                    if let album = deleting { Task { await store?.delete(album) } }
                }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Alle Fotos darin werden für die ganze Familie gelöscht. Das lässt sich nicht rückgängig machen.")
            }
        }
        .task {
            if store == nil { store = AlbumsStore(backend: app.backend, familyID: family.id) }
        }
    }

    @ViewBuilder
    private func content(_ store: AlbumsStore) -> some View {
        ScrollView {
            if let error = store.errorMessage {
                MessageRow(text: error).padding(.horizontal, 20)
            }
            if store.albums.isEmpty, store.hasLoaded {
                ContentUnavailableView {
                    Label("Noch kein Album", systemImage: "rectangle.stack.badge.plus")
                } description: {
                    Text("Leg das erste an, zum Beispiel für den letzten Urlaub.")
                } actions: {
                    Button("Album anlegen") {
                        newName = ""
                        showNewAlbum = true
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .frame(maxWidth: 240)
                    .accessibilityIdentifier("albums.addFirst")
                }
                .padding(.top, 60)
            } else {
                Text(summary(store.albums))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSoft)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .accessibilityIdentifier("albums.summary")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16, alignment: .top)], spacing: 16) {
                    ForEach(store.albums) { album in
                        NavigationLink(value: album) {
                            AlbumCard(album: album)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("album.\(album.name)")
                        .contextMenu {
                            Button("Umbenennen", systemImage: "pencil") {
                                renameText = album.name
                                renaming = album
                            }
                            Button("Löschen", systemImage: "trash", role: .destructive) { deleting = album }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        .refreshable { await store.load() }
        .overlay {
            if !store.hasLoaded, store.errorMessage == nil { ProgressView() }
        }
        // Lädt auch beim Zurückkommen aus einem Album neu, damit Anzahl und Titelbild stimmen.
        .onAppear { Task { await store.load() } }
    }

    private func summary(_ albums: [Album]) -> String {
        let photos = albums.reduce(0) { $0 + $1.photoCount }
        let albumText = albums.count == 1 ? "1 Album" : "\(albums.count) Alben"
        return "\(albumText) · \(photos == 1 ? "1 Foto" : "\(photos) Fotos")"
    }

    private var deleteTitle: String {
        "„\(deleting?.name ?? "")“ löschen?"
    }

    private var deletingBinding: Binding<Bool> {
        Binding { deleting != nil } set: { if !$0 { deleting = nil } }
    }
}

/// Ein kleines Blatt, das nach einem Namen fragt.
struct NameSheet: View {
    let title: String
    let placeholder: String
    let action: String
    @Binding var text: String
    let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool
    @State private var height: CGFloat = 260

    var body: some View {
        VStack(spacing: 14) {
            Text(title)
                .font(Theme.title(.title3))
                .accessibilityAddTraits(.isHeader)
            TextField(placeholder, text: $text)
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(save)
                .fieldStyle()
                .accessibilityIdentifier("name.field")
            Button(action, action: save)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(isEmpty)
                .accessibilityIdentifier("name.save")
            Button("Abbrechen") { dismiss() }
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(.horizontal, 24)
        .padding(.top, 30)
        .padding(.bottom, 8)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .presentationDetents([.height(height)])
        .presentationBackground(Theme.sheet)
        .presentationDragIndicator(.visible)
        .onAppear { focused = true }
    }

    private var isEmpty: Bool {
        text.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func save() {
        guard !isEmpty else { return }
        onSave()
        dismiss()
    }
}

/// Ein Album im Raster: eine große Fotokarte mit Name und Anzahl im Bild.
struct AlbumCard: View {
    let album: Album

    var body: some View {
        Color.clear
            .aspectRatio(4 / 5, contentMode: .fit)
            .overlay { RemoteImage(path: album.coverThumbPath) }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(album.name)
                        .font(Theme.title(.headline))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .font(.caption)
                        .opacity(0.9)
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
                .padding(.top, 44)
                .frame(maxWidth: .infinity, alignment: .leading)
                // Der Verlauf dunkelt das Foto unten ab, damit die Schrift auf jedem Bild lesbar bleibt.
                .background(LinearGradient(colors: [.clear, .black.opacity(0.72)], startPoint: .top, endPoint: .bottom))
            }
            .clipShape(.rect(cornerRadius: Theme.corner, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.35), radius: 16, y: 10)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        let count = album.photoCount == 1 ? "1 Foto" : "\(album.photoCount) Fotos"
        return album.createdByName.isEmpty ? count : "\(count) · von \(album.createdByName)"
    }
}

#Preview {
    let app = AppModel.preview
    AlbumsScreen(family: Family(id: "family-demo", name: "Familie Sonnenschein", inviteCode: "SUNNY234"))
        .environment(app)
        .environment(app.session)
}
