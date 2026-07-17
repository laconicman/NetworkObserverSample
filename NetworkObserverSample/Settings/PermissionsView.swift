import SwiftUI
import PermissionsKit

/// Settings ▸ Permissions (handoff §6, frame 9): the Location warning, the live system
/// permission rows, and the honest "Unavailable on iOS" section.
struct PermissionsView: View {
    // Received, not owned — and no bindings are derived from it, so the era table's
    // plain `let` applies (@Bindable is only for injected observables needing `$`).
    let service: PermissionService

    var body: some View {
        List {
            Section {
                Label {
                    Text("Location access is required to read the current Wi-Fi SSID/BSSID via NEHotspotNetwork. Without it, those fields read as **Unavailable**.")
                        .font(.footnote)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                }
            }
            .listRowBackground(Color.orange.opacity(0.12))

            Section {
                PermissionRow(
                    title: "Precise Location",
                    systemImage: "location.fill",
                    tint: service.location == .authorized ? .green : .red,
                    status: service.location.label,
                    statusColor: service.location == .authorized ? .green : .red
                ) {
                    if service.location == .notDetermined {
                        Button("Allow") { service.requestLocation() }.buttonStyle(.borderless)
                    } else if service.location == .denied {
                        Button("Open Settings") { service.openSystemSettings() }.buttonStyle(.borderless)
                    } else {
                        Image(systemName: "checkmark").foregroundStyle(.green)
                    }
                }

                PermissionRow(
                    title: "Notifications",
                    systemImage: "bell.fill",
                    tint: service.notifications == .authorized ? .green : .red,
                    status: service.notifications.label,
                    statusColor: service.notifications == .authorized ? .green : .red
                ) {
                    if service.notifications == .notDetermined {
                        Button("Allow") { service.requestNotifications() }.buttonStyle(.borderless)
                    } else if service.notifications == .denied {
                        Button("Open Settings") { service.openNotificationSettings() }.buttonStyle(.borderless)
                    } else {
                        Image(systemName: "checkmark").foregroundStyle(.green)
                    }
                }

                PermissionRow(
                    title: "Access Wi-Fi Information",
                    systemImage: "wifi",
                    tint: .blue,
                    status: service.wifiInfoEntitled ? "Entitlement enabled" : "Not enabled",
                    statusColor: service.wifiInfoEntitled ? .green : .red
                ) {
                    Image(systemName: "checkmark").foregroundStyle(.green)
                }
            } header: {
                Text("System permissions")
            } footer: {
                Text("Requests are presented with PermissionsKit. Denied permissions deep-link to the system Settings page.")
            }

            Section("Unavailable on iOS") {
                LabeledContent("Cellular signal (RSSI)", value: "No public API")
                LabeledContent("MAC address", value: "Spoofed since iOS 7")
            }
        }
        .navigationTitle("Permissions")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { service.refresh() }
    }
}

private struct PermissionRow<Trailing: View>: View {
    let title: String
    let systemImage: String
    let tint: Color
    let status: String
    let statusColor: Color
    let trailing: Trailing

    init(
        title: String, systemImage: String, tint: Color, status: String, statusColor: Color,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.status = status
        self.statusColor = statusColor
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(tint, in: .rect(cornerRadius: 7))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(status).font(.caption).foregroundStyle(statusColor)
            }
            Spacer()
            trailing
        }
    }
}

#Preview {
    NavigationStack {
        PermissionsView(service: PermissionService())
    }
}
