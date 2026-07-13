import SwiftUI
import UserNotifications

@main
struct NetworkObserverSampleApp: App {
    // The app owns the settings and the coordinator (`@State` preserves them across
    // redraws) and injects both into the environment. The coordinator reads the
    // settings, so they're created together here.
    @State private var settings: ObservationSettings
    @State private var coordinator: ObservationCoordinator
    @State private var permissions = PermissionService()
    // Retained here because `UNUserNotificationCenter.delegate` is weak; without
    // this delegate, foreground banners are silently dropped (the "notifications
    // don't work" bug).
    @State private var notificationPresenter: NotificationPresenter
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let settings = ObservationSettings()
        _settings = State(initialValue: settings)
        _coordinator = State(initialValue: ObservationCoordinator(settings: settings))

        let presenter = NotificationPresenter()
        _notificationPresenter = State(initialValue: presenter)
        UNUserNotificationCenter.current().delegate = presenter
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(settings)
                .environment(coordinator)
                .environment(permissions)
                // Read current PermissionsKit status at launch — `onChange` doesn't fire
                // for the initial `.active` value, so without this the UI shows stale
                // `.notDetermined` until the Settings tab is first opened.
                .task { permissions.refresh() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { permissions.refresh() }
                }
        }
    }
}
