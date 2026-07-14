import SwiftUI

/// Settings tab (handoff §6, frame 8): observe-event gates, notification options, a
/// link to Permissions, and About.
struct SettingsView: View {
    @Environment(ObservationSettings.self) private var settings
    @Environment(PermissionService.self) private var permissions
    @Environment(ObservationCoordinator.self) private var coordinator
    @Environment(LiveActivityController.self) private var liveActivity

    var body: some View {
        @Bindable var settings = settings

        NavigationStack {
            Form {
                Section("Observe events") {
                    Toggle("Path status", isOn: $settings.observePathStatus)
                    Toggle("Interface type", isOn: $settings.observeInterface)
                    Toggle("Expensive / Constrained", isOn: $settings.observeExpensiveConstrained)
                    Toggle("DNS & IP changes", isOn: $settings.observeDNSIP)
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("Wi-Fi SSID changes", isOn: ssidBinding)
                        if !permissions.locationAuthorized {
                            // Tapping the toggle prompts (first time) or opens Settings
                            // (once denied/restricted) — see ssidBinding.
                            Text(permissions.locationDenied
                                 ? "Location access is off — tap to open Location Services."
                                 : "Requires Location access — tap to allow.")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                }

                Section("Notifications") {
                    Toggle("Local notifications", isOn: notificationsBinding)
                    NavigationLink {
                        NotifyOnView(settings: settings)
                    } label: {
                        LabeledContent("Notify on", value: notifySummary)
                    }
                    .disabled(!settings.notificationsEnabled)
                    Toggle("Include interface name", isOn: $settings.includeInterfaceName)
                    Toggle("Include expensive flag", isOn: $settings.includeExpensiveFlag)
                }

                Section {
                    Toggle("Live Activity", isOn: liveActivityBinding)
                        .disabled(!liveActivity.activitiesEnabled || !coordinator.isObserving)
                } header: {
                    Text("Lock Screen")
                } footer: {
                    Text("""
                    Shows live status on the Lock Screen and in the Dynamic Island while \
                    observing. Updates flow while the app runs or is briefly woken in the \
                    background; the system ends the activity after ~8 h.\
                    \(liveActivity.activitiesEnabled ? "" : " Enable Live Activities for this app in Settings first.")
                    There's also a Home/Lock-Screen widget: long-press the Home Screen \
                    ▸ Edit ▸ Add Widget ▸ Network Observer.
                    """)
                }

                Section {
                    NavigationLink("Permissions") { PermissionsView(service: permissions) }
                }

                Section("About") {
                    LabeledContent("Library", value: "NetworkPathMonitor 1.1.0")
                    Link(destination: URL(string: "https://github.com/laconicman/NetworkPathMonitor")!) {
                        LabeledContent("Package", value: "GitHub")
                    }
                }
            }
            .navigationTitle("Settings")
            .onAppear { permissions.refresh() }
        }
    }

    /// Starts the activity with the current snapshot; ending is immediate. The toggle
    /// reflects `isActive`, so an activity ended elsewhere (stop, system 8 h limit
    /// after relaunch) reads back honestly.
    private var liveActivityBinding: Binding<Bool> {
        Binding(
            get: { liveActivity.isActive },
            set: { on in
                if on {
                    liveActivity.start(with: coordinator.snapshot)
                } else {
                    Task { await liveActivity.end() }
                }
            }
        )
    }

    /// Flipping SSID on while unauthorized prompts for Location (first time) or, once
    /// denied/restricted, deep-links to Settings instead of silently doing nothing.
    private var ssidBinding: Binding<Bool> {
        Binding(
            get: { settings.observeSSID && permissions.locationAuthorized },
            set: { newValue in
                guard newValue else { settings.observeSSID = false; return }
                if permissions.locationAuthorized {
                    settings.observeSSID = true
                } else if permissions.locationDenied {
                    permissions.openSystemSettings()
                } else {
                    permissions.requestLocation()
                }
            }
        )
    }

    /// Enabling notifications requests authorization the first time.
    private var notificationsBinding: Binding<Bool> {
        Binding(
            get: { settings.notificationsEnabled },
            set: { newValue in
                settings.notificationsEnabled = newValue
                if newValue { permissions.requestNotifications() }
            }
        )
    }

    private var notifySummary: String {
        switch settings.notifyOn.count {
        case 0: "None"
        case 1: settings.notifyOn.first!.title
        default: "\(settings.notifyOn.count) selected"
        }
    }
}

/// Multi-select of which events trigger a notification.
private struct NotifyOnView: View {
    @Bindable var settings: ObservationSettings

    var body: some View {
        List(ObservationSettings.NotifyEvent.allCases) { event in
            Button {
                if settings.notifyOn.contains(event) { settings.notifyOn.remove(event) }
                else { settings.notifyOn.insert(event) }
            } label: {
                HStack {
                    Text(event.title).foregroundStyle(.primary)
                    Spacer()
                    if settings.notifyOn.contains(event) {
                        Image(systemName: "checkmark").foregroundStyle(.tint)
                    }
                }
            }
        }
        .navigationTitle("Notify On")
        .navigationBarTitleDisplayMode(.inline)
    }
}
