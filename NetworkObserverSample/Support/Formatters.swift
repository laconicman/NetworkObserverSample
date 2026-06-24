import Foundation

enum Formatters {
    /// "9:32 AM"
    static let clock: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f
    }()

    /// "09:41:07.214"
    static let logTime: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    /// "Jun 23 · 09:41:07.2140"
    static let eventTimestamp: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d · HH:mm:ss.SSSS"
        return f
    }()

    /// "Today · Jun 23, 2026" / "Jun 22, 2026"
    static func daySection(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) {
            let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
            return "Today · \(f.string(from: date))"
        }
        let f = DateFormatter(); f.dateFormat = "MMM d, yyyy"
        return f.string(from: date)
    }
}
