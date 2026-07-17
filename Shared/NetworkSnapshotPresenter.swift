import SwiftUI

/// Maps a `NetworkSnapshot` to display values: the hero, the **canonically ordered**
/// flag chips, and the honest strings for restricted fields. One place so the Status
/// tab and any other surface read identically.
struct NetworkSnapshotPresenter {
    // Encapsulated: views consume the vocabulary below, never raw model fields —
    // one source of display truth. (A public snapshot invited quiet bypasses.)
    private let snapshot: NetworkSnapshot

    init(snapshot: NetworkSnapshot) {
        self.snapshot = snapshot
    }

    // MARK: Hero

    var headline: String {
        if snapshot.isTunnelWithoutUnderlay { return "VPN — No Network" }
        return snapshot.isOnline ? "Connected" : "Offline"
    }
    var heroSymbol: String { snapshot.heroSymbolName }

    var heroSubtitle: String {
        if snapshot.isTunnelWithoutUnderlay {
            let name = snapshot.primaryInterfaceName.map { " (\($0))" } ?? ""
            return "Tunnel up\(name) · no physical network"
        }
        guard snapshot.isOnline, let primary = snapshot.primaryInterface else { return "No connection" }
        let detail: String? = switch primary {
        case .wifi: snapshot.ssid.value
        case .cellular: snapshot.radioAccess.value
        default: snapshot.primaryInterfaceName
        }
        return detail.map { "\(primary.label) · \($0)" } ?? primary.label
    }

    var heroTint: Color {
        guard snapshot.isOnline else { return .secondary }
        if snapshot.isTunnelWithoutUnderlay { return .orange }
        // Orange accent for an expensive (e.g. cellular/hotspot) path — handoff §4.
        return snapshot.isExpensive ? .orange : .blue
    }

    // MARK: Flag chips — the three state flags in CANONICAL order:
    // status · expensive · constrained. (Interfaces live in the DETAILS → Path row,
    // matching the frames; this is the ordering the original question was about.)

    var statusChip: FlagChip.Model {
        switch snapshot.status {
        case .satisfied:
            snapshot.isTunnelWithoutUnderlay
                ? .init(title: "VPN Only", systemImage: "exclamationmark.triangle.fill", tint: .orange)
                : .init(title: "Online", systemImage: "checkmark.circle.fill", tint: .green)
        case .requiresConnection:
            .init(title: "Connecting", systemImage: "ellipsis.circle.fill", tint: .orange)
        case .unsatisfied:
            .init(title: "Offline", systemImage: "xmark.circle.fill", tint: .red)
        }
    }

    var expensiveChip: FlagChip.Model {
        snapshot.isExpensive
            ? .init(title: "Expensive", systemImage: "dollarsign.circle.fill", tint: .orange)
            : .init(title: "Low Cost", systemImage: nil, tint: .secondary)
    }

    var constrainedChip: FlagChip.Model {
        snapshot.isConstrained
            ? .init(title: "Constrained", systemImage: "tortoise.fill", tint: .orange)
            : .init(title: "Unrestricted", systemImage: nil, tint: .secondary)
    }

    var chips: [FlagChip.Model] { [statusChip, expensiveChip, constrainedChip] }

    // MARK: Path & reachability vocabulary (Status DETAILS, event snapshot rows)

    var unsatisfiedReason: String? { snapshot.unsatisfiedReason }
    var isExpensive: Bool { snapshot.isExpensive }
    var isConstrained: Bool { snapshot.isConstrained }
    var expensiveText: String { yesNo(snapshot.isExpensive) }
    var constrainedText: String { yesNo(snapshot.isConstrained) }
    var expensiveConstrainedText: String { "\(expensiveText) · \(constrainedText)" }
    var ipv4Text: String { yesNo(snapshot.supportsIPv4) }
    var ipv6Text: String { yesNo(snapshot.supportsIPv6) }
    var dnsText: String { yesNo(snapshot.supportsDNS) }
    var ipSupportText: String { "\(ipv4Text) · \(ipv6Text) · \(dnsText)" }
    var hasUsedMedia: Bool { !snapshot.usedInterfaces.isEmpty }

    // MARK: Addresses vocabulary

    var hasLocalIP: Bool { snapshot.localIPv4 != nil }
    var localIPText: String { snapshot.localIPv4 ?? "—" }
    var localIPv6Text: String? { snapshot.localIPv6 }
    var hasGateway: Bool { !snapshot.gateways.isEmpty }
    var gatewayText: String { snapshot.gateways.first ?? "—" }
    var hasInterfaceName: Bool { snapshot.primaryInterfaceName != nil }
    var interfaceNameText: String { snapshot.primaryInterfaceName ?? "—" }

    // MARK: Restricted-field vocabulary — text plus a `…Resolved` flag so rows can
    // dim the honest "Unavailable"/"Requires Location" states.

    var ssidText: String { display(snapshot.ssid) }
    var ssidResolved: Bool { isResolved(snapshot.ssid) }
    var bssidText: String { display(snapshot.bssid) }
    var bssidResolved: Bool { isResolved(snapshot.bssid) }
    var signalText: String { displaySignal(snapshot.wifiSignal) }
    var signalResolved: Bool { isResolved(snapshot.wifiSignal) }
    var radioAccessText: String { display(snapshot.radioAccess) }
    var radioAccessResolved: Bool { isResolved(snapshot.radioAccess) }
    var carrierText: String { display(snapshot.carrier) }
    var carrierResolved: Bool { isResolved(snapshot.carrier) }

    // MARK: Share text (Status toolbar's copy/share)

    var shareText: String {
        """
        Network Observer
        \(headline) — \(heroSubtitle)
        Status: \(statusLabel)
        Expensive: \(expensiveText) · Constrained: \(constrainedText)
        IPv4/IPv6/DNS: \(snapshot.supportsIPv4 ? "Y" : "N")/\(snapshot.supportsIPv6 ? "Y" : "N")/\(snapshot.supportsDNS ? "Y" : "N")
        Local IP: \(snapshot.localIPv4 ?? "—")
        SSID: \(ssidText)
        """
    }

    // MARK: Private helpers

    private func yesNo(_ value: Bool) -> String { value ? "Yes" : "No" }

    private func display(_ availability: Availability<String>) -> String {
        switch availability {
        case let .value(v): v
        case let .unavailable(reason): reason
        }
    }

    private func displaySignal(_ availability: Availability<Double>) -> String {
        switch availability {
        case let .value(v): "\(Int((v * 100).rounded()))%"
        case let .unavailable(reason): reason
        }
    }

    /// True when the value is genuinely present.
    private func isResolved(_ availability: Availability<some Any>) -> Bool {
        if case .value = availability { return true }
        return false
    }

    var statusLabel: String {
        switch snapshot.status {
        case .satisfied: "Satisfied"
        case .requiresConnection: "Requires connection"
        case .unsatisfied: "Unsatisfied"
        }
    }

    var interfaceDetail: String {
        guard let primary = snapshot.primaryInterface else { return "None" }
        return snapshot.primaryInterfaceName.map { "\(primary.label) · \($0)" } ?? primary.label
    }

    /// The media the path may send traffic over (1.1.0 `usesInterfaceType`). Reads
    /// differently from the primary under a VPN — the tunnel is primary (`Other`)
    /// while the physical medium still appears here.
    var usedMediaDetail: String {
        snapshot.usedInterfaces.isEmpty
            ? "—" : snapshot.usedInterfaces.map(\.label).joined(separator: ", ")
    }
}
