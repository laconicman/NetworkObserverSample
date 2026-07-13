import UserNotifications

/// Builds and posts the local notification for one change, honoring the user's
/// notify gates. Shared by the live coordinator (foreground / grace period) and
/// `BackgroundRefresher` (BGAppRefresh wake-ups), so both paths notify identically.
@MainActor
enum ChangeNotifier {

    static func notifyIfNeeded(
        _ change: Change, snapshot: NetworkSnapshot, settings: ObservationSettings
    ) async {
        guard settings.notificationsEnabled,
              let event = event(for: change, snapshot: snapshot),
              settings.notifyOn.contains(event) else { return }

        let content = UNMutableNotificationContent()
        content.title = "Network changed"
        content.body = body(for: change, snapshot: snapshot, settings: settings)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }

    private static func event(
        for change: Change, snapshot: NetworkSnapshot
    ) -> ObservationSettings.NotifyEvent? {
        if change.category == "interface" { return .interfaceChange }
        if change.category == "wifi" { return .ssidChange }
        if change.category == "path" {
            if !snapshot.isOnline { return .connectivityLoss }
            if change.message.contains("isExpensive changed: false → true") { return .becameExpensive }
        }
        return nil
    }

    private static func body(
        for change: Change, snapshot: NetworkSnapshot, settings: ObservationSettings
    ) -> String {
        var parts: [String] = [change.message]
        if settings.includeOnlineOffline { parts.append(snapshot.isOnline ? "Online" : "Offline") }
        if settings.includeInterfaceName, let name = snapshot.primaryInterfaceName { parts.append(name) }
        if settings.includeExpensiveFlag { parts.append(snapshot.isExpensive ? "Expensive" : "Low Cost") }
        if settings.includeSSID, let ssid = snapshot.ssid.value { parts.append(ssid) }
        return parts.joined(separator: " · ")
    }
}
