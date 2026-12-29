import FamilyCore
import FirebaseCore
import SwiftUI

@main
struct FamilyCloudApp: App {
    @State private var app = AppModel.make()

    init() {
        Theme.applyNavigationFonts()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .environment(app.session)
                .tint(Theme.accent)
                .preferredColorScheme(.dark)
        }
    }
}

/// Was die ganze App teilt: die Verbindung zum Server, die Anmeldung und der Bildspeicher.
@MainActor
@Observable
final class AppModel {
    let backend: any FamilyBackend
    let session: SessionStore
    let images: ImageStore
    /// Im Demo-Modus läuft die App ohne Server, mit einer Beispielfamilie im Arbeitsspeicher.
    let isDemo: Bool

    /// Fotos, die der Demo-Modus zum Ausprobieren anbietet.
    let demoPhotos: [PhotoUpload]

    init(backend: any FamilyBackend, isDemo: Bool, demoPhotos: [PhotoUpload] = []) {
        self.demoPhotos = demoPhotos
        self.backend = backend
        self.session = SessionStore(backend: backend)
        self.images = ImageStore(backend: backend)
        self.isDemo = isDemo
    }

    /// Mit einer `GoogleService-Info.plist` im Programm spricht die App mit Firebase.
    /// Fehlt die Datei oder steht `-demo` in den Startargumenten, startet der Demo-Modus.
    static func make() -> AppModel {
        let forcedDemo = ProcessInfo.processInfo.arguments.contains("-demo")
        let hasFirebaseConfig = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
        if hasFirebaseConfig, !forcedDemo {
            FirebaseApp.configure()
            return AppModel(backend: FirebaseBackend(), isDemo: false)
        }
        let photos = bundledDemoPhotos()
        return AppModel(backend: DemoBackend(seeded: true, delay: .milliseconds(120), samplePhotos: photos), isDemo: true, demoPhotos: photos)
    }

    /// Die mitgelieferten Beispielfotos (`demo-01.jpg` …), verkleinert wie echte Uploads.
    private static func bundledDemoPhotos() -> [PhotoUpload] {
        (Bundle.main.urls(forResourcesWithExtension: "jpg", subdirectory: nil) ?? [])
            .filter { $0.lastPathComponent.hasPrefix("demo-") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { try? Data(contentsOf: $0) }
            .compactMap(ImageScaler.prepare)
    }

    static var preview: AppModel { AppModel(backend: DemoBackend(seeded: true), isDemo: true) }
}
