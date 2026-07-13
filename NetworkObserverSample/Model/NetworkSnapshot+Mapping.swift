import NetworkPathMonitor

/// Maps the package's vocabulary (the `NetworkPath` mirror + the raw `NWPath`
/// escape hatch) into the app's Codable DTO. Lives in the app target — the DTO in
/// `Shared/` stays framework-free so the widget never links the package. Shared by
/// the live coordinator and the background refresher (single source of truth for
/// the mapping).
extension NetworkSnapshot {

    init(mirror: NetworkPath, raw: NWPath, probe: NetworkProbe.Result) {
        self.init(
            status: Self.status(mirror.status),
            interfaces: raw.availableInterfaces.map { Self.interface($0.type) },
            primaryInterfaceName: raw.availableInterfaces.first?.name,
            isExpensive: mirror.isExpensive,
            isConstrained: mirror.isConstrained,
            // 1.1.0: framework-captured `usesInterfaceType(_:)` — under a VPN this
            // still surfaces the physical medium while the primary shows `.other`.
            usedInterfaces: Self.displayOrder
                .filter { mirror.usesInterfaceType($0) }
                .map(Self.interface),
            unsatisfiedReason: Self.reasonLabel(mirror.unsatisfiedReason),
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

    /// Fixed display order for the used-media row (mirrors the package's probe list).
    private static let displayOrder: [NWInterface.InterfaceType] =
        [.wifi, .cellular, .wiredEthernet, .loopback, .other]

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

    /// `nil` for `.notAvailable` — the row only appears when the system gave a reason.
    private static func reasonLabel(_ reason: NWPath.UnsatisfiedReason) -> String? {
        switch reason {
        case .notAvailable: nil
        case .cellularDenied: "Cellular denied"
        case .wifiDenied: "Wi-Fi denied"
        case .localNetworkDenied: "Local network denied"
        case .vpnInactive: "VPN inactive"
        @unknown default: nil
        }
    }
}
