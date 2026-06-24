import Foundation

/// The App Group bridge between the app and the widget. The app writes the latest
/// `NetworkSnapshot` (plus the events-today count) on every change; the widget's
/// `TimelineProvider` reads it back. A widget cannot run `NWPathMonitor` itself, so
/// this shared container is the only state it sees.
enum SharedState {

    /// Must match the App Group entitlement on both targets.
    static let appGroupID = "group.com.laconicman.NetworkObserverSample"

    private static let snapshotKey = "latestSnapshot"
    private static let eventCountKey = "eventsToday"

    private static var defaults: UserDefaults? { UserDefaults(suiteName: appGroupID) }

    static func write(_ snapshot: NetworkSnapshot, eventsToday: Int) {
        guard let defaults, let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
        defaults.set(eventsToday, forKey: eventCountKey)
    }

    static func readSnapshot() -> NetworkSnapshot? {
        guard let data = defaults?.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(NetworkSnapshot.self, from: data)
    }

    static func readEventsToday() -> Int { defaults?.integer(forKey: eventCountKey) ?? 0 }
}
