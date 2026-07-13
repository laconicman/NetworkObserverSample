import UserNotifications

/// Presents notifications while the app is in the foreground. Without a center
/// delegate returning presentation options from `willPresent`, iOS silently drops
/// foreground banners — which reads as "notifications don't work" when testing with
/// the app open. Installed (and retained — the center's `delegate` is weak) by the
/// app at launch.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
