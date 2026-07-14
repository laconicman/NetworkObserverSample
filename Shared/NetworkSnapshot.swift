import Foundation

/// A `Codable`, `Sendable` snapshot of everything the UI renders for one network
/// state. Deliberately **self-contained** (no `Network`/`NetworkObserver` import) so
/// it can be written to the App Group by the app and decoded by the widget without
/// dragging the package into the extension. The coordinator maps the package's
/// `NetworkPath` / raw `NWPath` and app-level probes into this DTO.
struct NetworkSnapshot: Codable, Sendable, Equatable {

    // MARK: Path (from NetworkPath mirror)

    enum Status: String, Codable, Sendable { case satisfied, unsatisfied, requiresConnection }
    enum Interface: String, Codable, Sendable { case wifi, cellular, wiredEthernet, loopback, other }

    var status: Status
    /// Interface types in the system's preference order; `.first` is primary.
    var interfaces: [Interface]
    /// BSD name of the primary interface, e.g. `en0` / `pdp_ip0` (raw `NWInterface.name`).
    var primaryInterfaceName: String?
    var isExpensive: Bool
    var isConstrained: Bool
    /// Interface types the path may send traffic over (`usesInterfaceType(_:)`), in
    /// display order. Under a VPN the primary interface is the tunnel (typed `.other`)
    /// while the physical medium (Wi-Fi / cellular) can still appear here — the
    /// package's 1.1.0 VPN caveat, rendered honestly.
    var usedInterfaces: [Interface]
    /// Why the path is unsatisfied (e.g. "VPN inactive"), when the system says.
    var unsatisfiedReason: String?

    // MARK: Reachability + addresses (from raw NWPath)

    var supportsIPv4: Bool
    var supportsIPv6: Bool
    var supportsDNS: Bool
    /// Gateway endpoint descriptions (`NWPath.gateways`, iOS 17+).
    var gateways: [String]
    var localIPv4: String?
    var localIPv6: String?

    // MARK: Restricted fields (app-level probes) — honest availability

    var ssid: Availability<String>
    var bssid: Availability<String>
    /// Coarse Wi-Fi signal 0…1 (`NEHotspotNetwork.signalStrength`).
    var wifiSignal: Availability<Double>
    /// Radio access technology label (LTE, 5G NR, …).
    var radioAccess: Availability<String>
    var carrier: Availability<String>

    // MARK: When captured

    var capturedAt: Date

    var primaryInterface: Interface? { interfaces.first }
    var isOnline: Bool { status == .satisfied }

    /// A satisfied path whose only usable medium is the tunnel itself — no physical
    /// underlay (Wi-Fi / cellular / wired) in the used set. Typical of kill-switch
    /// VPNs after the real network went away: the system honestly keeps the path
    /// `.satisfied` over `utun`, but traffic has nowhere to go. Rendered as its own
    /// warning state instead of "Connected".
    var isTunnelWithoutUnderlay: Bool {
        isOnline && primaryInterface == .other
            && !usedInterfaces.contains { $0 == .wifi || $0 == .cellular || $0 == .wiredEthernet }
    }
}

/// A value the platform may refuse to provide. Carries the honest reason the demo
/// shows verbatim ("Requires Location", "Unavailable", "Deprecated", "No public API",
/// "Spoofed since iOS 7") rather than silently omitting the field.
enum Availability<Value: Codable & Sendable & Equatable>: Codable, Sendable, Equatable {
    case value(Value)
    case unavailable(reason: String)

    var value: Value? { if case let .value(v) = self { v } else { nil } }
}

extension NetworkSnapshot {
    /// The state before observation starts (Status tab's idle/dimmed state, and the
    /// widget's placeholder).
    static let idle = NetworkSnapshot(
        status: .unsatisfied,
        interfaces: [],
        primaryInterfaceName: nil,
        isExpensive: false,
        isConstrained: false,
        usedInterfaces: [],
        unsatisfiedReason: nil,
        supportsIPv4: false,
        supportsIPv6: false,
        supportsDNS: false,
        gateways: [],
        localIPv4: nil,
        localIPv6: nil,
        ssid: .unavailable(reason: "Unavailable"),
        bssid: .unavailable(reason: "Unavailable"),
        wifiSignal: .unavailable(reason: "Unavailable"),
        radioAccess: .unavailable(reason: "Unavailable"),
        carrier: .unavailable(reason: "Deprecated"),
        capturedAt: .distantPast
    )
}
