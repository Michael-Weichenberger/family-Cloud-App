import FamilyCore
import SwiftUI

/// Entscheidet, was zu sehen ist: Anmeldung, Familienwahl oder die Alben.
struct RootView: View {
    @Environment(SessionStore.self) private var session

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch session.state {
            case .loading:
                ProgressView()
                    .controlSize(.large)
            case .signedOut:
                WelcomeView()
                    .transition(.opacity)
            case .needsFamily(let user):
                FamilySetupView(userName: user.name)
                    .transition(.opacity)
            case .ready(_, let family):
                AlbumsScreen(family: family)
                    .id(family.id)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: phase)
        .task { await session.start() }
    }

    /// Nur der Wechsel zwischen den Bildschirmen wird animiert, nicht jede Änderung an Nutzer oder Familie.
    private var phase: Int {
        switch session.state {
        case .loading: 0
        case .signedOut: 1
        case .needsFamily: 2
        case .ready: 3
        }
    }
}

#Preview {
    let app = AppModel.preview
    RootView()
        .environment(app)
        .environment(app.session)
}
