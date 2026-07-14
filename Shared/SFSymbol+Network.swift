import Foundation

/// SF Symbol names for network concepts, shared by the app and the widget so both
/// render the same iconography (handoff §8).
extension NetworkSnapshot.Interface {
    var symbolName: String {
        switch self {
        case .wifi: "wifi"
        case .cellular: "antenna.radiowaves.left.and.right"
        case .wiredEthernet: "cable.connector"
        case .loopback: "arrow.triangle.2.circlepath"
        case .other: "network"
        }
    }

    var label: String {
        switch self {
        case .wifi: "Wi-Fi"
        case .cellular: "Cellular"
        case .wiredEthernet: "Wired"
        case .loopback: "Loopback"
        case .other: "Other"
        }
    }
}

extension NetworkSnapshot {
    /// Hero symbol: the primary interface when online, `wifi.slash` when not, and
    /// `network.slash` for a tunnel with no physical underlay.
    var heroSymbolName: String {
        guard isOnline, let primary = primaryInterface else { return "wifi.slash" }
        if isTunnelWithoutUnderlay { return "network.slash" }
        return primary.symbolName
    }
}
