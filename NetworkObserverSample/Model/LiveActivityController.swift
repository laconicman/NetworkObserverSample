// `Activity`'s async methods (`update`/`end`) aren't Sendable-annotated in the SDK;
// calling them from the main actor is documented usage — downgrade the sending checks.
@preconcurrency import ActivityKit
import Observation

/// Owns the app's single network-status Live Activity: requested from the Settings
/// toggle, updated on every published snapshot, ended when observation stops.
///
/// Honest liveness: updates flow while the app process runs — foreground, the ~30 s
/// background grace, and tier-1 `BGAppRefreshTask` wakes. Navigation/media apps stay
/// current because they hold location/audio background modes; this sample doesn't,
/// so between wakes the Lock Screen shows the last known state. The system also ends
/// any activity on its own after ~8 h.
@MainActor
@Observable
final class LiveActivityController {

    private(set) var isActive = false
    @ObservationIgnored private var activity: Activity<NetworkActivityAttributes>?

    init() {
        // Adopt an activity that survived an app relaunch so the toggle stays honest.
        activity = Activity<NetworkActivityAttributes>.activities.first
        isActive = activity != nil
    }

    /// Mirrors the user's system-level Live Activities switch for this app.
    var activitiesEnabled: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    /// The Settings toggle's intent: start showing live status or stop. Ending is
    /// immediate; `isActive` reads back honestly either way (Course 4.4: the binding
    /// forwards, the controller decides).
    func setActive(_ active: Bool, with snapshot: NetworkSnapshot) {
        if active {
            start(with: snapshot)
        } else {
            Task { await end() }
        }
    }

    func start(with snapshot: NetworkSnapshot) {
        guard activity == nil, activitiesEnabled else { return }
        activity = try? Activity.request(
            attributes: NetworkActivityAttributes(startedAt: .now),
            content: .init(state: .init(snapshot: snapshot), staleDate: nil)
        )
        isActive = activity != nil
    }

    func update(_ snapshot: NetworkSnapshot) async {
        await activity?.update(.init(state: .init(snapshot: snapshot), staleDate: nil))
    }

    func end() async {
        await activity?.end(nil, dismissalPolicy: .immediate)
        activity = nil
        isActive = false
    }

    /// Tier-1 wakes don't build the app's object graph — update whatever activities
    /// exist directly.
    static func updateAll(_ snapshot: NetworkSnapshot) async {
        for activity in Activity<NetworkActivityAttributes>.activities {
            await activity.update(.init(state: .init(snapshot: snapshot), staleDate: nil))
        }
    }
}
