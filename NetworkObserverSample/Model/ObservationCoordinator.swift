import Observation
import OSLog
import CoreLocation
import WidgetKit
import UserNotifications
import NetworkObserver // the package — re-exports Network (NWPath, NWInterface, …)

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

    @ObservationIgnored private let monitor = NetworkPathMonitor()
    @ObservationIgnored private let probe = NetworkProbe()
    @ObservationIgnored private let settings: ObservationSettings
    @ObservationIgnored private let locationManager = CLLocationManager()
    @ObservationIgnored private var observationTask: Task<Void, Never>?
    @ObservationIgnored private var hasIngested = false

    init(settings: ObservationSettings) {
        self.settings = settings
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
    }

    // MARK: Ingest one path

    private func ingest(_ raw: NWPath) async {
        let mirror = NetworkPath(raw) // the package's value mirror (chips + Path section)
        let primaryName = raw.availableInterfaces.first?.name
        let isWiFi = mirror.primaryInterface == .wifi
        let isCellular = mirror.primaryInterface == .cellular

        let enrichment = await probe.enrich(
            primaryInterfaceName: primaryName,
            isWiFi: isWiFi,
            isCellular: isCellular,
            locationAuthorized: locationAuthorized
        )
        guard !Task.isCancelled else { return }

        let previous = snapshot
        let new = Self.snapshot(mirror: mirror, raw: raw, name: primaryName, probe: enrichment)

        // First path after start() is the baseline (old == nil); diff thereafter.
        let changes = ChangeDetector.changes(from: hasIngested ? previous : nil, to: new, gates: settings.gates)
        hasIngested = true
        for change in changes {
            log(change, snapshot: new)
            await notifyIfNeeded(change, snapshot: new)
        }

        snapshot = new
        eventCount += changes.count
        SharedState.write(new, eventsToday: eventCount)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private var locationAuthorized: Bool {
        switch locationManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: true
        default: false
        }
    }

    // MARK: NWPath → NetworkSnapshot mapping

    private static func snapshot(
        mirror: NetworkPath, raw: NWPath, name: String?, probe: NetworkProbe.Result
    ) -> NetworkSnapshot {
        NetworkSnapshot(
            status: status(mirror.status),
            interfaces: raw.availableInterfaces.map { interface($0.type) },
            primaryInterfaceName: name,
            isExpensive: mirror.isExpensive,
            isConstrained: mirror.isConstrained,
            supportsIPv4: raw.supportsIPv4,
            supportsIPv6: raw.supportsIPv6,
            supportsDNS: raw.supportsDNS,
            gateways: raw.gateways.map { "\($0)" },
            localIPv4: probe.localIPv4,
            localIPv6: probe.localIPv6,
            ssid: probe.ssid,
            bssid: probe.bssid,
            wifiSignal: probe.wifiSignal,
            radioAccess: probe.radioAccess,
            carrier: probe.carrier,
            capturedAt: .now
        )
    }

    private static func status(_ s: NWPath.Status) -> NetworkSnapshot.Status {
        switch s {
        case .satisfied: .satisfied
        case .requiresConnection: .requiresConnection
        case .unsatisfied: .unsatisfied
        @unknown default: .unsatisfied
        }
    }

    private static func interface(_ t: NWInterface.InterfaceType) -> NetworkSnapshot.Interface {
        switch t {
        case .wifi: .wifi
        case .cellular: .cellular
        case .wiredEthernet: .wiredEthernet
        case .loopback: .loopback
        case .other: .other
        @unknown default: .other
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

    // MARK: Notifications

    private func notifyIfNeeded(_ change: Change, snapshot: NetworkSnapshot) async {
        guard settings.notificationsEnabled, let event = Self.notifyEvent(for: change, snapshot: snapshot),
              settings.notifyOn.contains(event) else { return }

        let content = UNMutableNotificationContent()
        content.title = "Network changed"
        content.body = body(for: change, snapshot: snapshot)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }

    private static func notifyEvent(
        for change: Change, snapshot: NetworkSnapshot
    ) -> ObservationSettings.NotifyEvent? {
        if change.category == "interface" { return .interfaceChange }
        if change.category == "wifi" { return .ssidChange }
        if change.category == "path" {
            if !snapshot.isOnline { return .connectivityLoss }
            if change.message.contains("isExpensive changed: false → true") { return .becameExpensive }
        }
        return nil
    }

    private func body(for change: Change, snapshot: NetworkSnapshot) -> String {
        var parts: [String] = [change.message]
        if settings.includeOnlineOffline { parts.append(snapshot.isOnline ? "Online" : "Offline") }
        if settings.includeInterfaceName, let name = snapshot.primaryInterfaceName { parts.append(name) }
        if settings.includeExpensiveFlag { parts.append(snapshot.isExpensive ? "Expensive" : "Low Cost") }
        if settings.includeSSID, let ssid = snapshot.ssid.value { parts.append(ssid) }
        return parts.joined(separator: " · ")
    }
}

extension ObservationSettings {
    var gates: ChangeDetector.Gates {
        .init(pathStatus: observePathStatus, interface: observeInterface,
              expensiveConstrained: observeExpensiveConstrained, dnsIP: observeDNSIP, ssid: observeSSID)
    }
}
