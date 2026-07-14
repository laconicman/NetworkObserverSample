import ActivityKit
import Foundation

/// The Live Activity contract, compiled into both the app (which requests and
/// updates the activity) and the widget extension (which renders it). The content
/// state is simply the shared snapshot, so the Lock Screen and Dynamic Island read
/// through the same `NetworkSnapshotPresenter` as every other surface.
struct NetworkActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var snapshot: NetworkSnapshot
    }

    /// When observation for this activity began (static for the activity's lifetime).
    var startedAt: Date
}
