import SwiftUI

@main
struct NetworkObserverSampleApp: App {
    // The app owns the settings and the coordinator (`@State` preserves them across
    // redraws) and injects both into the environment. The coordinator reads the
    // settings, so they're created together here.
    @State private var settings: ObservationSettings
    @State private var coordinator: ObservationCoordinator
    @State private var permissions = PermissionService()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let settings = ObservationSettings()
        _settings = State(initialValue: settings)
        _coordinator = State(initialValue: ObservationCoordinator(settings: settings))
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(settings)
                .environment(coordinator)
                .environment(permissions)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { permissions.refresh() }
                }
        }
    }
}
