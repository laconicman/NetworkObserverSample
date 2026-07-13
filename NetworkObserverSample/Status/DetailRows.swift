import SwiftUI

/// A label + trailing value row used throughout the DETAILS sections (handoff §4.3).
/// `resolved == false` dims the value, which is how the honest restricted states
/// ("Requires Location", "Unavailable", "Deprecated", "No public API") read.
struct DetailRow: View {
    let label: String
    let value: String
    var mono = false
    var resolved = true
    var emphasizeValue = false

    var body: some View {
        HStack {
            Text(label)
            Spacer(minLength: 12)
            Text(value)
                .font(mono ? .system(.body, design: .monospaced) : .body)
                .foregroundStyle(valueStyle)
                .multilineTextAlignment(.trailing)
        }
    }

    private var valueStyle: Color {
        if emphasizeValue { return .orange }
        return resolved ? .secondary : Color.secondary.opacity(0.6)
    }
}

private func yesNo(_ b: Bool) -> String { b ? "Yes" : "No" }

/// The DETAILS sections built from the snapshot. Split out so `StatusView` stays
/// readable.
struct StatusDetailSections: View {
    let presenter: NetworkSnapshotPresenter

    private var s: NetworkSnapshot { presenter.snapshot }

    var body: some View {
        Section("Path") {
            DetailRow(label: "Status", value: presenter.statusLabel)
            if let reason = s.unsatisfiedReason {
                // 1.1.0 `unsatisfiedReason` — e.g. "VPN inactive" when a required
                // VPN is down.
                DetailRow(label: "Reason", value: reason, emphasizeValue: true)
            }
            DetailRow(label: "Interface", value: presenter.interfaceDetail)
            // 1.1.0 `usesInterfaceType` — under a VPN the primary shows the tunnel
            // (Other) while the physical medium still appears here.
            DetailRow(label: "Uses", value: presenter.usedMediaDetail,
                      resolved: !s.usedInterfaces.isEmpty)
            DetailRow(label: "Expensive", value: yesNo(s.isExpensive), emphasizeValue: s.isExpensive)
            DetailRow(label: "Constrained", value: yesNo(s.isConstrained), emphasizeValue: s.isConstrained)
        }

        Section("Reachability") {
            DetailRow(label: "IPv4", value: yesNo(s.supportsIPv4))
            DetailRow(label: "IPv6", value: yesNo(s.supportsIPv6))
            DetailRow(label: "DNS", value: yesNo(s.supportsDNS))
        }

        Section("Addresses") {
            DetailRow(label: "Local IP", value: s.localIPv4 ?? "—", mono: true, resolved: s.localIPv4 != nil)
            if let ipv6 = s.localIPv6 {
                DetailRow(label: "Local IPv6", value: ipv6, mono: true)
            }
            DetailRow(label: "Gateway", value: s.gateways.first ?? "—",
                      mono: !s.gateways.isEmpty, resolved: !s.gateways.isEmpty)
            DetailRow(label: "Interface", value: s.primaryInterfaceName ?? "—",
                      mono: s.primaryInterfaceName != nil, resolved: s.primaryInterfaceName != nil)
        }

        Section {
            DetailRow(label: "SSID", value: presenter.display(s.ssid),
                      resolved: presenter.isResolved(s.ssid))
            DetailRow(label: "BSSID", value: presenter.display(s.bssid), mono: presenter.isResolved(s.bssid),
                      resolved: presenter.isResolved(s.bssid))
            DetailRow(label: "Signal", value: presenter.displaySignal(s.wifiSignal),
                      resolved: presenter.isResolved(s.wifiSignal))
        } header: {
            Text("Wi-Fi")
        } footer: {
            if !presenter.isResolved(s.ssid) {
                Text("SSID/BSSID need the Access Wi-Fi Information entitlement and Location access — see Settings ▸ Permissions.")
            }
        }

        Section("Cellular") {
            DetailRow(label: "Radio access", value: presenter.display(s.radioAccess),
                      resolved: presenter.isResolved(s.radioAccess))
            DetailRow(label: "Carrier", value: presenter.display(s.carrier),
                      resolved: presenter.isResolved(s.carrier))
        }
    }
}
