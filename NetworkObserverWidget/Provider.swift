import WidgetKit

/// One timeline entry = the latest snapshot the app wrote to the App Group.
struct NetworkEntry: TimelineEntry {
    let date: Date
    let snapshot: NetworkSnapshot
    let eventsToday: Int

    static let placeholder = NetworkEntry(date: .now, snapshot: .idle, eventsToday: 0)
}

/// A widget can't run `NWPathMonitor`, so it reads the snapshot the app publishes to
/// the App Group on every change. We emit a single current entry and `.atEnd`; the app
/// drives refreshes via `WidgetCenter.reloadAllTimelines()` when the path changes.
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> NetworkEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (NetworkEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NetworkEntry>) -> Void) {
        completion(Timeline(entries: [currentEntry()], policy: .atEnd))
    }

    private func currentEntry() -> NetworkEntry {
        NetworkEntry(
            date: .now,
            snapshot: SharedState.readSnapshot() ?? .idle,
            eventsToday: SharedState.readEventsToday()
        )
    }
}
