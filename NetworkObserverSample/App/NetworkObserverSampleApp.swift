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
    @State private var liveActivity: LiveActivityController
    // Retained here because `UNUserNotificationCenter.delegate` is weak; without
    // this delegate, foreground banners are silently dropped (the "notifications
    // don't work" bug).
    @State private var notificationPresenter: NotificationPresenter
    // Tier 0: keep observing ~30s after backgrounding (system-granted grace).
    @State private var backgroundGrace: UIBackgroundTaskIdentifier = .invalid
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let settings = ObservationSettings()
        _settings = State(initialValue: settings)
        let coordinator = ObservationCoordinator(settings: settings)
        _coordinator = State(initialValue: coordinator)
        let liveActivity = LiveActivityController()
        _liveActivity = State(initialValue: liveActivity)
        coordinator.liveActivity = liveActivity

        let presenter = NotificationPresenter()
        _notificationPresenter = State(initialValue: presenter)
        UNUserNotificationCenter.current().delegate = presenter

        // Must happen before the app finishes launching.
        BackgroundRefresher.register()
    }

    // MARK: Background grace — an assertion that lets the observation Task keep
    // receiving path updates (and posting notifications) for the ~30s the system
    // grants after backgrounding, instead of suspending immediately.

    private func beginBackgroundGrace() {
        endBackgroundGrace()
        backgroundGrace = UIApplication.shared.beginBackgroundTask(withName: "ObservationGrace") {
            endBackgroundGrace()
        }
    }

    private func endBackgroundGrace() {
        guard backgroundGrace != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundGrace)
        backgroundGrace = .invalid
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(settings)
                .environment(coordinator)
                .environment(permissions)
                .environment(liveActivity)
                // Read current PermissionsKit status at launch — `onChange` doesn't fire
                // for the initial `.active` value, so without this the UI shows stale
                // `.notDetermined` until the Settings tab is first opened.
                .task { permissions.refresh() }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        permissions.refresh()
                        endBackgroundGrace()
                    case .background:
                        beginBackgroundGrace()          // Tier 0: ~30s more observation
                        BackgroundRefresher.schedule()  // Tier 1: book a wake-up
                    default:
                        break
                    }
                }
        }
    }
}
