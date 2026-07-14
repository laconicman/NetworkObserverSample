import Observation
import OSLog
import CoreLocation
import WidgetKit
import NetworkPathMonitor // the package — re-exports Network (NWPath, NWInterface, …)

/// Owns the package's observation lifecycle and the current snapshot, and fans each
/// change out to OSLog, the App Group (widget), and notifications.
///
/// **§0 adaptation.** The package is a `struct NetworkPathMonitor` that is an
/// `AsyncSequence` — there is no `.shared`, `.start()/.stop()`, or Combine publisher.
/// We model start/stop by **owning the `Task` that iterates the stream**: `start()`
/// launches it, `stop()` cancels it (the package's `AsyncStream.onTermination` then
/// tears the underlying `NWPathMonitor` down — no leak). We iterate `nwPaths()` (raw
/// `NWPath`) so we can read `supportsIPv4/IPv6/DNS` + `gateways`, and derive
/// `NetworkPath(raw)` for the mirror-backed fields — exactly the package's
/// "mirror for the common case, raw escape hatch for the rest" design.
@MainActor
@Observable
final class ObservationCoordinator {

    private(set) var snapshot: NetworkSnapshot = .idle
    private(set) var isObserving = false
    private(set) var startedAt: Date?
    private(set) var eventCount = 0

    @ObservationIgnored private let monitor = PathMonitor()
    @ObservationIgnored private let probe = NetworkProbe()
    @ObservationIgnored private let settings: ObservationSettings
    @ObservationIgnored private let locationManager = CLLocationManager()
    @ObservationIgnored private let authWatcher = AuthorizationWatcher()
    @ObservationIgnored private var observationTask: Task<Void, Never>?
    @ObservationIgnored private var hasIngested = false
    @ObservationIgnored private var lastRaw: NWPath?
    /// Owned by the App; snapshots fan out to it alongside OSLog/App Group/widget.
    @ObservationIgnored weak var liveActivity: LiveActivityController?

    init(settings: ObservationSettings) {
        self.settings = settings
        // Location authorization changes (including the global Location Services
        // switch) don't emit a path event, so the SSID would stay stale until the
        // next network change. The delegate fires on every transition — re-probe.
        locationManager.delegate = authWatcher
        authWatcher.onChange = { [weak self] in self?.reprobe() }
    }

    // MARK: Lifecycle (modeled on top of the AsyncSequence)

    func start() {
        guard observationTask == nil else { return }
        isObserving = true
        startedAt = .now
        eventCount = 0
        hasIngested = false
        observationTask = Task { [weak self] in
            guard let self else { return }
            // Iterate the package's raw-NWPath stream; cancelling this Task ends it.
            for await raw in monitor.nwPaths() {
                await self.ingest(raw)
            }
        }
    }

    func stop() {
        observationTask?.cancel()
        observationTask = nil
        isObserving = false
        startedAt = nil
        snapshot = .idle
        lastRaw = nil
        // A Live Activity showing "Offline" because observation stopped would lie —
        // end it instead.
        Task { [liveActivity] in await liveActivity?.end() }
    }

    /// Re-run enrichment against the most recent path — authorization changed, not
    /// the network, so the stream won't emit on its own. The diff then reports the
    /// SSID transition (e.g. "Requires Location" → value) like any other change.
    func reprobe() {
        guard isObserving, let raw = lastRaw else { return }
        Task { await ingest(raw) }
    }

    // MARK: Ingest one path

    private func ingest(_ raw: NWPath) async {
        lastRaw = raw
        let mirror = NetworkPath(raw) // the package's value mirror (chips + Path section)
        // 1.1.0: ask `usesInterfaceType(_:)`, not `primaryInterface == .wifi` — under
        // a VPN the primary is the tunnel (`.other`) while the physical medium still
        // carries the traffic, and the SSID/radio probes should still run.
        let enrichment = await probe.enrich(
            primaryInterfaceName: raw.availableInterfaces.first?.name,
            isWiFi: mirror.usesInterfaceType(.wifi),
            isCellular: mirror.usesInterfaceType(.cellular),
            locationAuthorized: locationAuthorized
        )
        guard !Task.isCancelled else { return }

        let previous = snapshot
        let new = NetworkSnapshot(mirror: mirror, raw: raw, probe: enrichment)

        // First path after start() is the baseline (old == nil); diff thereafter.
        let changes = ChangeDetector.changes(from: hasIngested ? previous : nil, to: new, gates: settings.gates)
        hasIngested = true
        for change in changes {
            log(change, snapshot: new)
            await ChangeNotifier.notifyIfNeeded(change, snapshot: new, settings: settings)
        }

        snapshot = new
        eventCount += changes.count
        SharedState.write(new, eventsToday: eventCount)
        WidgetCenter.shared.reloadAllTimelines()
        await liveActivity?.update(new)
    }

    private var locationAuthorized: Bool {
        switch locationManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: true
        default: false
        }
    }

    // MARK: OSLog write — the event store the History tab reads back

    /// Embed a compact JSON of the snapshot after `SnapshotLog.sentinel` so the History
    /// detail can recover the full state from the persisted log line (handoff §5). The
    /// row shows only the human text before the sentinel.
    private func log(_ change: Change, snapshot: NetworkSnapshot) {
        let logger = Logger(subsystem: "net.observer", category: change.category)
        let json = (try? JSONEncoder().encode(snapshot)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
        logger.log(
            level: change.severity.osLogType,
            "\(change.message, privacy: .public)\(SnapshotLog.sentinel, privacy: .public)\(json, privacy: .public)"
        )
    }

}

/// `locationManagerDidChangeAuthorization` arrives on the runloop the manager was
/// created on — the main actor here — including when the user flips the global
/// Location Services switch and returns to the app. The `@preconcurrency`
/// conformance asserts that isolation at runtime instead of `assumeIsolated`.
@MainActor
private final class AuthorizationWatcher: NSObject, @preconcurrency CLLocationManagerDelegate {
    var onChange: (() -> Void)?

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onChange?()
    }
}

extension ObservationSettings {
    var gates: ChangeDetector.Gates {
        .init(pathStatus: observePathStatus, interface: observeInterface,
              expensiveConstrained: observeExpensiveConstrained, dnsIP: observeDNSIP, ssid: observeSSID)
    }
}
