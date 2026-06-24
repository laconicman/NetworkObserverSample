import SwiftUI
import WidgetKit

/// Routes each widget family to its layout (handoff §7, frames 10–11).
struct NetworkObserverWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: NetworkEntry

    var body: some View {
        switch family {
        case .systemSmall: SmallWidgetView(entry: entry)
        case .systemMedium: MediumWidgetView(entry: entry)
        case .accessoryInline: InlineWidgetView(entry: entry)
        case .accessoryCircular: CircularWidgetView(entry: entry)
        case .accessoryRectangular: RectangularWidgetView(entry: entry)
        default: SmallWidgetView(entry: entry)
        }
    }
}

// MARK: - Home Screen

private struct SmallWidgetView: View {
    let entry: NetworkEntry
    var s: NetworkSnapshot { entry.snapshot }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: s.heroSymbolName)
                    .font(.title2)
                    .foregroundStyle(s.isOnline ? .blue : .secondary)
                Spacer()
                Text("\(entry.eventsToday)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(s.isOnline ? "Online" : "Offline")
                .font(.title2.bold())
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            HStack(spacing: 6) {
                MiniChip(s.isOnline ? "Online" : "Offline", color: s.isOnline ? .green : .red)
                MiniChip(s.isExpensive ? "Expensive" : "Low Cost", color: s.isExpensive ? .orange : .secondary)
            }
        }
    }

    private var subtitle: String {
        if let ssid = s.ssid.value { return ssid }
        return s.primaryInterface?.label ?? "No interface"
    }
}

private struct MediumWidgetView: View {
    let entry: NetworkEntry
    var s: NetworkSnapshot { entry.snapshot }

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: s.heroSymbolName)
                .font(.system(size: 40))
                .foregroundStyle(s.isOnline ? .blue : .secondary)
                .frame(width: 64)
            VStack(alignment: .leading, spacing: 6) {
                Text(s.isOnline ? "Online" : "Offline").font(.title.bold())
                Text(s.primaryInterface.map { "\($0.label)\(s.ssid.value.map { " · \($0)" } ?? "")" } ?? "No interface")
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                HStack(spacing: 6) {
                    MiniChip(s.isExpensive ? "Expensive" : "Low Cost", color: s.isExpensive ? .orange : .secondary)
                    MiniChip(s.isConstrained ? "Constrained" : "Unrestricted", color: s.isConstrained ? .orange : .secondary)
                    Spacer()
                    Text("\(entry.eventsToday) events").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct MiniChip: View {
    let title: String
    let color: Color
    init(_ title: String, color: Color) { self.title = title; self.color = color }
    var body: some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(color.opacity(0.15), in: .capsule)
            .foregroundStyle(color)
    }
}

// MARK: - Lock Screen accessories

private struct InlineWidgetView: View {
    let entry: NetworkEntry
    var s: NetworkSnapshot { entry.snapshot }
    var body: some View {
        let parts = [s.primaryInterface?.label, s.isOnline ? "Online" : "Offline", s.isExpensive ? "Expensive" : "Low Cost"]
        Label(parts.compactMap { $0 }.joined(separator: " · "), systemImage: s.heroSymbolName)
    }
}

private struct CircularWidgetView: View {
    let entry: NetworkEntry
    var body: some View {
        Image(systemName: entry.snapshot.heroSymbolName)
            .font(.title2)
            .widgetAccentable()
    }
}

private struct RectangularWidgetView: View {
    let entry: NetworkEntry
    var s: NetworkSnapshot { entry.snapshot }
    var body: some View {
        VStack(alignment: .leading) {
            Label(s.isOnline ? "Online" : "Offline", systemImage: s.heroSymbolName)
                .font(.headline).widgetAccentable()
            Text(s.primaryInterface.map { "\($0.label)\(s.ssid.value.map { " · \($0)" } ?? "")" } ?? "No interface")
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }
}
