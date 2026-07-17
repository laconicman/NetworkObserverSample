import Observation
import OSLog

/// Reads the app's own OSLog entries back via `OSLogStore` — **the event log is OSLog
/// itself** (handoff §3/§5), no second database. Reading can be slow on a large store,
/// so the work runs off the main actor.
@MainActor
@Observable
final class LogStore {
    private(set) var events: [LogEvent] = []
    private(set) var isLoading = false

    /// One day of events, newest day first (the History list's sections).
    struct DaySection: Identifiable {
        let day: Date
        let events: [LogEvent]
        var id: Date { day }
        var title: String { Formatters.daySection(day) }
    }

    /// The screen-level derivation the History list renders: level/time filtering
    /// happens at `load`; the live search query narrows and day-groups here — one
    /// home for the whole pipeline instead of half in the store, half in the view.
    func sections(matching query: String) -> [DaySection] {
        let groups = Dictionary(grouping: events(matching: query)) {
            Calendar.current.startOfDay(for: $0.date)
        }
        return groups.keys.sorted(by: >).map { DaySection(day: $0, events: groups[$0]!) }
    }

    /// The share/export payload for the currently visible events.
    func exportText(matching query: String) -> String {
        events(matching: query).map(\.exportLine).joined(separator: "\n")
    }

    private func events(matching query: String) -> [LogEvent] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return events }
        return events.filter {
            $0.message.lowercased().contains(q) || $0.category.lowercased().contains(q)
        }
    }

    func load(filter: LogFilter) async {
        isLoading = true
        let minLevel = filter.minLevel
        let since = filter.range.since
        events = await Task.detached(priority: .userInitiated) {
            Self.read(minLevel: minLevel, since: since)
        }.value
        isLoading = false
    }

    /// `.currentProcessIdentifier` needs no special entitlement for the app's own logs.
    nonisolated private static func read(minLevel: Severity, since: Date) -> [LogEvent] {
        guard let store = try? OSLogStore(scope: .currentProcessIdentifier) else { return [] }
        let position = store.position(date: since)
        let predicate = NSPredicate(format: "subsystem == %@", "net.observer")
        guard let entries = try? store.getEntries(at: position, matching: predicate) else { return [] }
        return entries
            .compactMap { $0 as? OSLogEntryLog }
            .filter { Severity($0.level) >= minLevel }
            .map(LogEvent.init)
            .reversed() // newest first
    }
}
