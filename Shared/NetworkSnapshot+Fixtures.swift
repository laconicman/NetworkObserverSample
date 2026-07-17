import Foundation

// Central preview fixtures (Course 7.5): the app's four canonical states, defined
// once, so previews stay literal one-liners instead of each rebuilding sample data.
// Shared because both the app's and the widget's previews render snapshots.
extension NetworkSnapshot {

    /// Healthy home Wi-Fi — the deck's frame-1 state.
    static let sampleWiFi = NetworkSnapshot(
        status: .satisfied,
        interfaces: [.wifi],
        primaryInterfaceName: "en0",
        isExpensive: false,
        isConstrained: false,
        usedInterfaces: [.wifi],
        unsatisfiedReason: nil,
        supportsIPv4: true,
        supportsIPv6: true,
        supportsDNS: true,
        gateways: ["192.168.1.1"],
        localIPv4: "192.168.1.42",
        localIPv6: nil,
        ssid: .value("HomeNet-5G"),
        bssid: .value("aa:bb:cc:dd:ee:ff"),
        wifiSignal: .value(0.82),
        radioAccess: .unavailable(reason: "Not on cellular"),
        carrier: .unavailable(reason: "Deprecated (iOS 16)"),
        capturedAt: .now
    )

    /// Expensive cellular — the deck's frame-2 state (orange accents).
    static let sampleCellularExpensive = NetworkSnapshot(
        status: .satisfied,
        interfaces: [.cellular],
        primaryInterfaceName: "pdp_ip0",
        isExpensive: true,
        isConstrained: false,
        usedInterfaces: [.cellular],
        unsatisfiedReason: nil,
        supportsIPv4: true,
        supportsIPv6: true,
        supportsDNS: true,
        gateways: [],
        localIPv4: "10.121.7.8",
        localIPv6: nil,
        ssid: .unavailable(reason: "Not on Wi-Fi"),
        bssid: .unavailable(reason: "Not on Wi-Fi"),
        wifiSignal: .unavailable(reason: "Not on Wi-Fi"),
        radioAccess: .value("LTE"),
        carrier: .unavailable(reason: "Deprecated (iOS 16)"),
        capturedAt: .now
    )

    /// No usable path.
    static let sampleOffline = NetworkSnapshot(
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
        carrier: .unavailable(reason: "Deprecated (iOS 16)"),
        capturedAt: .now
    )

    /// Kill-switch VPN after the physical network died: satisfied over `utun` with
    /// no underlay — renders as "VPN — No Network".
    static let sampleTunnelOnly = NetworkSnapshot(
        status: .satisfied,
        interfaces: [.other],
        primaryInterfaceName: "utun5",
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
        carrier: .unavailable(reason: "Deprecated (iOS 16)"),
        capturedAt: .now
    )
}
