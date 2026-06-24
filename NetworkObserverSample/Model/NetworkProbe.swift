import Foundation
import CoreTelephony
import NetworkExtension
import Darwin

/// App-level enrichment for the fields the package deliberately doesn't vend
/// (SSID/BSSID/signal, radio access, carrier, local IP). Each getter returns an
/// `Availability<T>` so the UI can show the honest restricted state rather than a
/// blank. Pure data gathering — no UI, `Sendable`, callable from the coordinator.
///
/// NOTE: none of these are App-Store-*unsafe*. SSID/signal use the public
/// `NEHotspotNetwork` (behind the `wifi-info` entitlement + Location); radio uses the
/// public `CoreTelephony` API; local IP uses `getifaddrs`. The genuinely impossible
/// fields (cellular RSSI, real MAC) are never queried — the UI states "No public API"
/// / "Spoofed since iOS 7". If a future demo adds a private/unsafe call, fence it in
/// `#if DEBUG` and tag it `// APP-STORE-UNSAFE`.
struct NetworkProbe: Sendable {

    struct Result: Sendable {
        var localIPv4: String?
        var localIPv6: String?
        var ssid: Availability<String>
        var bssid: Availability<String>
        var wifiSignal: Availability<Double>
        var radioAccess: Availability<String>
        var carrier: Availability<String>
    }

    func enrich(
        primaryInterfaceName: String?,
        isWiFi: Bool,
        isCellular: Bool,
        locationAuthorized: Bool
    ) async -> Result {
        let (ssid, bssid, signal) = await wifiFields(isWiFi: isWiFi, locationAuthorized: locationAuthorized)
        return Result(
            localIPv4: primaryInterfaceName.flatMap { localIP(for: $0, family: AF_INET) },
            localIPv6: primaryInterfaceName.flatMap { localIP(for: $0, family: AF_INET6) },
            ssid: ssid,
            bssid: bssid,
            wifiSignal: signal,
            radioAccess: radioAccess(isCellular: isCellular),
            // CTCarrier is deprecated since iOS 16 and returns a placeholder — never real.
            carrier: .unavailable(reason: "Deprecated (iOS 16)")
        )
    }

    // MARK: Wi-Fi (NEHotspotNetwork) — entitlement + Location gated

    private func wifiFields(
        isWiFi: Bool,
        locationAuthorized: Bool
    ) async -> (Availability<String>, Availability<String>, Availability<Double>) {
        guard isWiFi else {
            let reason = "Not on Wi-Fi"
            return (.unavailable(reason: reason), .unavailable(reason: reason), .unavailable(reason: reason))
        }
        guard locationAuthorized else {
            let reason = "Requires Location"
            return (.unavailable(reason: reason), .unavailable(reason: reason), .unavailable(reason: reason))
        }
        guard let net = await currentHotspot() else {
            let reason = "Unavailable"
            return (.unavailable(reason: reason), .unavailable(reason: reason), .unavailable(reason: reason))
        }
        return (.value(net.ssid), .value(net.bssid), .value(net.signal))
    }

    /// Bridges `NEHotspotNetwork.fetchCurrent`'s callback to async, extracting only
    /// the `Sendable` fields so nothing non-`Sendable` crosses the continuation.
    private func currentHotspot() async -> (ssid: String, bssid: String, signal: Double)? {
        await withCheckedContinuation { continuation in
            NEHotspotNetwork.fetchCurrent { network in
                if let network {
                    continuation.resume(returning: (network.ssid, network.bssid, network.signalStrength))
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    // MARK: Radio access (CoreTelephony)

    private func radioAccess(isCellular: Bool) -> Availability<String> {
        guard isCellular else { return .unavailable(reason: "Not on cellular") }
        let info = CTTelephonyNetworkInfo()
        guard let tech = info.serviceCurrentRadioAccessTechnology?.values.first else {
            return .unavailable(reason: "Unavailable")
        }
        return .value(Self.radioLabel(tech))
    }

    static func radioLabel(_ constant: String) -> String {
        switch constant {
        case CTRadioAccessTechnologyNR: "5G NR"
        case CTRadioAccessTechnologyNRNSA: "5G NSA"
        case CTRadioAccessTechnologyLTE: "LTE"
        case CTRadioAccessTechnologyWCDMA, CTRadioAccessTechnologyHSDPA, CTRadioAccessTechnologyHSUPA: "3G"
        case CTRadioAccessTechnologyEdge: "EDGE"
        case CTRadioAccessTechnologyGPRS: "GPRS"
        case CTRadioAccessTechnologyCDMA1x, CTRadioAccessTechnologyeHRPD,
             CTRadioAccessTechnologyCDMAEVDORev0, CTRadioAccessTechnologyCDMAEVDORevA,
             CTRadioAccessTechnologyCDMAEVDORevB: "CDMA"
        default: "Cellular"
        }
    }

    // MARK: Local IP (getifaddrs) — handoff §6

    private func localIP(for iface: String, family: Int32) -> String? {
        var ptr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ptr) == 0, let first = ptr else { return nil }
        defer { freeifaddrs(ptr) }
        for i in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let f = i.pointee
            guard let addr = f.ifa_addr else { continue }
            let saFamily = addr.pointee.sa_family
            guard saFamily == UInt8(family), String(cString: f.ifa_name) == iface else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(addr, socklen_t(addr.pointee.sa_len),
                        &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
            let ip = host.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
            // IPv6 link-local addresses carry a %en0 scope suffix — trim for display.
            return ip.split(separator: "%").first.map(String.init) ?? ip
        }
        return nil
    }
}
