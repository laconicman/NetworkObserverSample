import BackgroundTasks
import WidgetKit
import NetworkPathMonitor

/// Tier-1 liveness: opportunistic `BGAppRefreshTask` wake-ups. The system grants
/// them at its discretion (typically tens of minutes apart, never guaranteed, and
/// not at all after a force quit) — so this is *best-effort* "notify even when
/// suspended", not real-time. On each wake: sample the current path once, diff it
/// against the last snapshot in the App Group, notify + refresh the widget, and
/// re-schedule the next wake-up.
enum BackgroundRefresher {

    /// Carries a non-Sendable value across an isolation boundary the SDK hasn't
    /// annotated. Every use documents why the transfer is actually safe.
    private struct UncheckedSendable<Value>: @unchecked Sendable {
        let value: Value
    }

    /// Must match `BGTaskSchedulerPermittedIdentifiers` in the Info.plist.
    static let taskID = "com.laconicman.NetworkObserverSample.refresh"

    /// Call before the app finishes launching (App.init). The handler runs on the
    /// main queue (`using: .main`) so the non-Sendable `BGAppRefreshTask` never has
    /// to cross an isolation boundary — everything happens in the main-actor region.
    static func register() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: taskID, using: .main) { task in
            // Safety: BGTaskScheduler hands `task` to this one handler (on the main
            // queue, per `using:`) and never touches it concurrently afterward — the
            // SDK just doesn't spell `sending` on the parameter yet, so the region
            // checker can't prove the ownership transfer. The box carries it into
            // the main-actor region, where everything downstream stays. Drop this
            // when the SDK annotates the API.
            guard let refresh = task as? BGAppRefreshTask else { return }
            let box = UncheckedSendable(value: refresh)
            MainActor.assumeIsolated { handle(box.value) }
        }
    }

    /// Ask for a wake-up no earlier than 15 minutes out. Safe to call repeatedly —
    /// re-submitting replaces the pending request. Errors (e.g. Background App
    /// Refresh disabled by the user) are non-fatal by design.
    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: taskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    @MainActor
    private static func handle(_ task: BGAppRefreshTask) {
        schedule() // keep the chain alive: each wake books the next one
        let work = Task { await refreshOnce() } // inherits the main actor
        task.expirationHandler = { work.cancel() }
        Task { @MainActor in
            await work.value
            task.setTaskCompleted(success: !work.isCancelled)
        }
    }

    /// One sample → diff → notify → publish cycle. `@MainActor` because the
    /// settings store and the notifier are main-actor types; the await points
    /// (first path, probe, notification add) all suspend rather than block.
    @MainActor
    static func refreshOnce() async {
        let monitor = PathMonitor()
        var iterator = monitor.nwPaths().makeAsyncIterator()
        guard let raw = await iterator.next(), !Task.isCancelled else { return }

        let mirror = NetworkPath(raw)
        // No Wi-Fi probe fields in the background: NEHotspotNetwork needs the app
        // active with Location — pass `locationAuthorized: false` so SSID renders
        // the honest "Requires Location" and the diff stays quiet about it.
        let enrichment = await NetworkProbe().enrich(
            primaryInterfaceName: raw.availableInterfaces.first?.name,
            isWiFi: mirror.usesInterfaceType(.wifi),
            isCellular: mirror.usesInterfaceType(.cellular),
            locationAuthorized: false
        )
        guard !Task.isCancelled else { return }

        let settings = ObservationSettings()
        let new = NetworkSnapshot(mirror: mirror, raw: raw, probe: enrichment)
        let changes = ChangeDetector.changes(
            from: SharedState.readSnapshot(), to: new, gates: settings.gates
        )
        for change in changes {
            await ChangeNotifier.notifyIfNeeded(change, snapshot: new, settings: settings)
        }
        SharedState.write(new, eventsToday: SharedState.readEventsToday() + changes.count)
        WidgetCenter.shared.reloadAllTimelines()
        await LiveActivityController.updateAll(new)
    }
}
