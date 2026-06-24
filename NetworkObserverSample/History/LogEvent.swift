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
