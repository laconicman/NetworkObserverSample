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
