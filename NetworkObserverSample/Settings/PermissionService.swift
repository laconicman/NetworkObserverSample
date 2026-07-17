import Observation
import UIKit
import PermissionsKit
import LocationPermission
import NotificationPermission

/// Wraps PermissionsKit requests + status reads for the Permissions screen (frame 9)
/// and the SSID gate. Refreshed on foreground.
@MainActor
@Observable
final class PermissionService {
    private(set) var location: Permission.Status = .notDetermined
    private(set) var notifications: Permission.Status = .notDetermined

    /// The Access-Wi-Fi-Information entitlement is declared on the target, so it ships
    /// enabled in a signed build. (There's no runtime API to introspect it.)
    let wifiInfoEntitled = true

    var locationAuthorized: Bool { location == .authorized }
    /// Denied or restricted (PermissionsKit maps `.restricted` — e.g. Location Services
    /// switched off system-wide — onto `.denied`). The user must re-enable it in Settings;
    /// there's nothing left to prompt for.
    var locationDenied: Bool { location == .denied }

    private var notificationPermission: Permission { Permission.notification([.alert, .badge, .sound]) }

    func refresh() {
        location = Permission.location(access: .whenInUse).status
        notifications = notificationPermission.status
    }

    func requestLocation() {
        Permission.location(access: .whenInUse).request { [weak self] in self?.refresh() }
    }

    func requestNotifications() {
        notificationPermission.request { [weak self] in self?.refresh() }
    }

    // MARK: Settings-toggle intents — the decision trees live here, not in Binding
    // setters (Course 4.4/7.2: bindings are pipes; controllers decide).

    /// Enable SSID observation if permitted; otherwise route the user to the right
    /// permission step — prompt on first ask, deep-link to Settings once
    /// denied/restricted (nothing is left to prompt for).
    func setSSIDObservation(_ enabled: Bool, in settings: ObservationSettings) {
        guard enabled else {
            settings.observeSSID = false
            return
        }
        if locationAuthorized {
            settings.observeSSID = true
        } else if locationDenied {
            openSystemSettings()
        } else {
            requestLocation()
        }
    }

    /// Persist the notifications gate; first enable also requests authorization.
    func setNotifications(_ enabled: Bool, in settings: ObservationSettings) {
        settings.notificationsEnabled = enabled
        if enabled { requestNotifications() }
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    /// Deep-links straight to this app's Notifications settings subpage (public API).
    func openNotificationSettings() {
        guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

extension Permission.Status {
    var label: String {
        switch self {
        case .authorized: "Authorized"
        case .denied: "Denied"
        case .notDetermined: "Not determined"
        case .notSupported: "Not supported"
        @unknown default: "Unknown"
        }
    }
}
