import SwiftUI

/// Maps a `NetworkSnapshot` to display values: the hero, the **canonically ordered**
/// flag chips, and the honest strings for restricted fields. One place so the Status
/// tab and any other surface read identically.
struct NetworkSnapshotPresenter {
    let snapshot: NetworkSnapshot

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

    // MARK: Restricted-field display

    func display(_ availability: Availability<String>) -> String {
        switch availability {
        case let .value(v): v
        case let .unavailable(reason): reason
        }
    }

    func displaySignal(_ availability: Availability<Double>) -> String {
        switch availability {
        case let .value(v): "\(Int((v * 100).rounded()))%"
        case let .unavailable(reason): reason
        }
    }

    /// True when the value is genuinely present (drives `.secondary` styling for the
    /// honest "Unavailable"/"Requires Location" rows).
    func isResolved(_ availability: Availability<some Any>) -> Bool {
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
