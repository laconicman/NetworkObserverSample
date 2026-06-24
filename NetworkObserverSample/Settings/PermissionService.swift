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

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

extension Permission.Status {
    var label: String {
        switch self {
        case .authorized: "Authorized"
        case .denied: "Denied"
        case .notDetermined: "Not determined"
        @unknown default: "Unknown"
        }
    }
}
