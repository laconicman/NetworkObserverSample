import Foundation

/// The History filters (handoff §5): minimum severity, time range, and whether to show
/// per-row log metadata.
struct LogFilter: Equatable {
    var minLevel: Severity = .notice
    var range: TimeRange = .day
    var showMetadata = true
    var query = ""

    enum TimeRange: String, CaseIterable, Identifiable {
        case hour, day, week, all
        var id: String { rawValue }
        var title: String {
            switch self {
            case .hour: "Last hour"
            case .day: "Last 24h"
            case .week: "Last 7d"
            case .all: "All"
            }
        }
        var since: Date {
            switch self {
            case .hour: .now.addingTimeInterval(-3600)
            case .day: .now.addingTimeInterval(-86_400)
            case .week: .now.addingTimeInterval(-604_800)
            case .all: .distantPast
            }
        }
    }

    var minLevelTitle: String {
        switch minLevel {
        case .debug: "Debug & up"
        case .info: "Info & up"
        case .notice: "Notice & up"
        case .error: "Error & up"
        case .fault: "Fault only"
        }
    }
}
