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

/// The DETAILS sections built from the presenter's vocabulary. Split out so
/// `StatusView` stays readable. Takes the presenter whole as a deliberate course-5.3
/// allowance: an app-local leaf rendering ~20 values, previewable from a literal
/// snapshot — but it never reads raw model fields, only presenter vocabulary.
struct StatusDetailSections: View {
    let presenter: NetworkSnapshotPresenter

    var body: some View {
        Section("Path") {
            DetailRow(label: "Status", value: presenter.statusLabel)
            if let reason = presenter.unsatisfiedReason {
                // 1.1.0 `unsatisfiedReason` — e.g. "VPN inactive" when a required
                // VPN is down.
                DetailRow(label: "Reason", value: reason, emphasizeValue: true)
            }
            DetailRow(label: "Interface", value: presenter.interfaceDetail)
            // 1.1.0 `usesInterfaceType` — under a VPN the primary shows the tunnel
            // (Other) while the physical medium still appears here.
            DetailRow(label: "Uses", value: presenter.usedMediaDetail,
                      resolved: presenter.hasUsedMedia)
            DetailRow(label: "Expensive", value: presenter.expensiveText,
                      emphasizeValue: presenter.isExpensive)
            DetailRow(label: "Constrained", value: presenter.constrainedText,
                      emphasizeValue: presenter.isConstrained)
        }

        Section("Reachability") {
            DetailRow(label: "IPv4", value: presenter.ipv4Text)
            DetailRow(label: "IPv6", value: presenter.ipv6Text)
            DetailRow(label: "DNS", value: presenter.dnsText)
        }

        Section("Addresses") {
            DetailRow(label: "Local IP", value: presenter.localIPText,
                      mono: true, resolved: presenter.hasLocalIP)
            if let ipv6 = presenter.localIPv6Text {
                DetailRow(label: "Local IPv6", value: ipv6, mono: true)
            }
            DetailRow(label: "Gateway", value: presenter.gatewayText,
                      mono: presenter.hasGateway, resolved: presenter.hasGateway)
            DetailRow(label: "Interface", value: presenter.interfaceNameText,
                      mono: presenter.hasInterfaceName, resolved: presenter.hasInterfaceName)
        }

        Section {
            DetailRow(label: "SSID", value: presenter.ssidText,
                      resolved: presenter.ssidResolved)
            DetailRow(label: "BSSID", value: presenter.bssidText,
                      mono: presenter.bssidResolved, resolved: presenter.bssidResolved)
            DetailRow(label: "Signal", value: presenter.signalText,
                      resolved: presenter.signalResolved)
        } header: {
            Text("Wi-Fi")
        } footer: {
            if !presenter.ssidResolved {
                Text("SSID/BSSID need the Access Wi-Fi Information entitlement and Location access — see Settings ▸ Permissions.")
            }
        }

        Section("Cellular") {
            DetailRow(label: "Radio access", value: presenter.radioAccessText,
                      resolved: presenter.radioAccessResolved)
            DetailRow(label: "Carrier", value: presenter.carrierText,
                      resolved: presenter.carrierResolved)
        }
    }
}

#Preview("Wi-Fi") {
    List { StatusDetailSections(presenter: .init(snapshot: .sampleWiFi)) }
}

#Preview("VPN · no underlay") {
    List { StatusDetailSections(presenter: .init(snapshot: .sampleTunnelOnly)) }
}

#Preview("One row") {
    List { DetailRow(label: "SSID", value: "Requires Location", resolved: false) }
}
