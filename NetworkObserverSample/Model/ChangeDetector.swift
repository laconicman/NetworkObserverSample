import Foundation
import OSLog
import SwiftUI

/// Severity shared by the writer (coordinator → OSLog) and the reader (History).
enum Severity: Int, Comparable, CaseIterable {
    case debug, info, notice, error, fault

    static func < (lhs: Severity, rhs: Severity) -> Bool { lhs.rawValue < rhs.rawValue }

    var osLogType: OSLogType {
        switch self {
        case .debug: .debug
        case .info: .info
        case .notice: .default
        case .error: .error
        case .fault: .fault
        }
    }

    init(_ level: OSLogEntryLog.Level) {
        switch level {
        case .debug: self = .debug
        case .info: self = .info
        case .notice: self = .notice
        case .error: self = .error
        case .fault: self = .fault
        case .undefined: self = .notice
        @unknown default: self = .notice
        }
    }

    var label: String { String(describing: self).uppercased() }

    /// Handoff §5 severity → color.
    var color: Color {
        switch self {
        case .debug, .info: .secondary
        case .notice: .blue
        case .error: .orange
        case .fault: .red
        }
    }
}

/// The sentinel that separates a log line's human message from its embedded snapshot
/// JSON. Nonisolated so both the writer (coordinator, `@MainActor`) and the reader
/// (`LogStore`, off-main) can use it.
enum SnapshotLog {
    static let sentinel = " ⟦snapshot⟧ "
}

/// One log-worthy difference between two snapshots.
struct Change: Equatable {
    var severity: Severity
    var category: String   // path / interface / wifi / dns / lifecycle
    var message: String
}

/// Pure diff: the changes worth logging from `old` → `new`, filtered by the user's
/// OBSERVE EVENTS gates. Constructible inputs → unit-testable (unlike raw `NWPath`).
enum ChangeDetector {
    static func changes(
        from old: NetworkSnapshot?,
        to new: NetworkSnapshot,
        gates: Gates
    ) -> [Change] {
        var out: [Change] = []

        // First observation establishes the baseline path state.
        if old == nil, gates.pathStatus {
            out.append(pathChange(new))
        }

        if let old {
            if gates.pathStatus, old.status != new.status {
                out.append(pathChange(new))
            }
            // A kill-switch VPN keeps the path `.satisfied` over `utun` after the
            // real network dies — the status never flips, so surface the underlay
            // transition explicitly.
            if gates.pathStatus, old.isTunnelWithoutUnderlay != new.isTunnelWithoutUnderlay {
                out.append(new.isTunnelWithoutUnderlay
                    ? Change(severity: .error, category: "path",
                             message: "VPN tunnel lost its underlying network — likely offline")
                    : Change(severity: .notice, category: "path",
                             message: "VPN tunnel regained an underlying network"))
            }
            if gates.interface, old.primaryInterface != new.primaryInterface {
                let from = old.primaryInterface?.label ?? "none"
                let to = new.primaryInterface?.label ?? "none"
                out.append(Change(severity: .info, category: "interface",
                                  message: "Interface changed: \(from) → \(to)"))
            }
            // The used-media set (1.1.0 `usesInterfaceType`) can change while the
            // primary stays put — e.g. a VPN engaging (primary → Other, Wi-Fi still
            // used) or losing the cellular fallback under the tunnel.
            if gates.interface, old.usedInterfaces != new.usedInterfaces {
                let list = new.usedInterfaces.isEmpty
                    ? "none" : new.usedInterfaces.map(\.label).joined(separator: ", ")
                out.append(Change(severity: .info, category: "interface",
                                  message: "Usable media: \(list)"))
            }
            if gates.expensiveConstrained, old.isExpensive != new.isExpensive {
                out.append(Change(severity: .notice, category: "path",
                                  message: "isExpensive changed: \(old.isExpensive) → \(new.isExpensive)"))
            }
            if gates.expensiveConstrained, old.isConstrained != new.isConstrained {
                out.append(Change(severity: .notice, category: "path",
                                  message: "isConstrained changed: \(old.isConstrained) → \(new.isConstrained)"))
            }
            if gates.dnsIP, old.supportsDNS != new.supportsDNS {
                out.append(Change(severity: .debug, category: "dns",
                                  message: "DNS support changed: \(old.supportsDNS) → \(new.supportsDNS)"))
            }
            if gates.dnsIP, (old.supportsIPv4, old.supportsIPv6) != (new.supportsIPv4, new.supportsIPv6) {
                out.append(Change(severity: .debug, category: "dns",
                                  message: "Reachability changed: IPv4 \(yn(new.supportsIPv4)) · IPv6 \(yn(new.supportsIPv6))"))
            }
            if gates.dnsIP, old.localIPv4 != new.localIPv4, let ip = new.localIPv4 {
                out.append(Change(severity: .debug, category: "dns",
                                  message: "Local IP updated: \(ip)"))
            }
            if gates.ssid, old.ssid != new.ssid, let ssid = new.ssid.value {
                out.append(Change(severity: .info, category: "wifi",
                                  message: "SSID resolved: \(ssid)"))
            }
        }
        return out
    }

    private static func pathChange(_ s: NetworkSnapshot) -> Change {
        if s.isOnline {
            let iface = s.primaryInterface?.label ?? "interface"
            let name = s.primaryInterfaceName.map { " (\($0))" } ?? ""
            return Change(severity: .notice, category: "path", message: "Path satisfied · \(iface)\(name)")
        } else {
            // 1.1.0: the system can say why — e.g. "VPN inactive" when a required
            // VPN is down — which beats a generic "offline".
            let reason = s.unsatisfiedReason ?? "no available interface"
            return Change(severity: .error, category: "path", message: "Path unsatisfied · \(reason)")
        }
    }

    private static func yn(_ b: Bool) -> String { b ? "Yes" : "No" }

    /// The subset of `ObservationSettings` the detector reads — passed explicitly so
    /// the function stays pure and testable.
    struct Gates {
        var pathStatus: Bool
        var interface: Bool
        var expensiveConstrained: Bool
        var dnsIP: Bool
        var ssid: Bool
    }
}
