import Foundation
import OSLog

/// One decoded OSLog entry written by the coordinator. The human message and the full
/// `NetworkSnapshot` are recovered by splitting `composedMessage` on `SnapshotLog.sentinel`.
struct LogEvent: Identifiable, Equatable {
    let id: String
    let date: Date
    let severity: Severity
    let subsystem: String
    let category: String
    let message: String
    let snapshot: NetworkSnapshot?
    let processID: Int
    let threadID: UInt64
}

// The OSLog decoder lives in an extension so the compiler-generated memberwise
// init survives (Course 3.4) — previews and tests construct LogEvent from literals.
extension LogEvent {
    init(_ entry: OSLogEntryLog) {
        let composed = entry.composedMessage
        if let range = composed.range(of: SnapshotLog.sentinel) {
            message = String(composed[..<range.lowerBound])
            let json = String(composed[range.upperBound...])
            snapshot = json.data(using: .utf8).flatMap { try? JSONDecoder().decode(NetworkSnapshot.self, from: $0) }
        } else {
            message = composed
            snapshot = nil
        }
        date = entry.date
        severity = Severity(entry.level)
        subsystem = entry.subsystem
        category = entry.category
        processID = Int(entry.processIdentifier)
        threadID = entry.threadIdentifier
        id = "\(entry.date.timeIntervalSince1970)-\(entry.threadIdentifier)-\(composed.hashValue)"
    }
}

// MARK: - Display (formatting lives on the formatted type — Course 7.2)

extension LogEvent {
    /// "09:41:07.214"
    var timeText: String { Formatters.logTime.string(from: date) }

    /// "Jun 23 · 09:41:07.2140" (detail-sheet header).
    var timestampText: String { Formatters.eventTimestamp.string(from: date) }

    /// The dense metadata line under a History row.
    var metadataLine: String { "\(timeText) · \(severity.label) · \(subsystem) · \(category)" }

    /// "0x3f1"
    var threadHex: String { "0x\(String(threadID, radix: 16))" }

    /// "path · 14213 · 0x3f1" (detail-sheet log metadata).
    var categoryLine: String { "\(category) · \(processID) · \(threadHex)" }

    /// One line of the History share/export payload.
    var exportLine: String { "\(timeText) \(severity.label) \(category): \(message)" }
}

// MARK: - Fixture (previews; Course 7.5 — sample data lives on the type, once)

extension LogEvent {
    static let sample = LogEvent(
        id: "sample-1",
        date: .now,
        severity: .notice,
        subsystem: "net.observer",
        category: "path",
        message: "Path satisfied · Wi-Fi (en0)",
        snapshot: .sampleWiFi,
        processID: 14213,
        threadID: 0x3f1
    )
}
