import SwiftUI
import WidgetKit

/// Routes each widget family to its layout (handoff §7, frames 10–11). Holding the
/// entry here is legitimate — this is the coordination point; the family views
/// themselves store only the values they render (Course 3.2), bridged by
/// `init(entry:)` conveniences that build the presenter once each (Course 3.4).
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
    let symbolName: String
    let tint: Color
    let headline: String
    let subtitle: String
    let eventsToday: Int
    let statusChip: FlagChip.Model
    let expensiveChip: FlagChip.Model

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: symbolName)
                    .font(.title2)
                    .foregroundStyle(tint)
                Spacer()
                Text("\(eventsToday)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(headline)
                .font(.title2.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            HStack(spacing: 6) {
                MiniChip(statusChip)
                MiniChip(expensiveChip)
            }
        }
    }
}

extension SmallWidgetView {
    init(entry: NetworkEntry) {
        let presenter = NetworkSnapshotPresenter(snapshot: entry.snapshot)
        self.init(
            symbolName: presenter.heroSymbol,
            tint: presenter.heroTint,
            headline: presenter.headline,
            subtitle: presenter.heroSubtitle,
            eventsToday: entry.eventsToday,
            statusChip: presenter.statusChip,
            expensiveChip: presenter.expensiveChip
        )
    }
}

private struct MediumWidgetView: View {
    let symbolName: String
    let tint: Color
    let headline: String
    let subtitle: String
    let eventsToday: Int
    let expensiveChip: FlagChip.Model
    let constrainedChip: FlagChip.Model

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: symbolName)
                .font(.system(size: 40))
                .foregroundStyle(tint)
                .frame(width: 64)
            VStack(alignment: .leading, spacing: 6) {
                Text(headline)
                    .font(.title.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(subtitle)
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                HStack(spacing: 6) {
                    MiniChip(expensiveChip)
                    MiniChip(constrainedChip)
                    Spacer()
                    Text("\(eventsToday) events").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

extension MediumWidgetView {
    init(entry: NetworkEntry) {
        let presenter = NetworkSnapshotPresenter(snapshot: entry.snapshot)
        self.init(
            symbolName: presenter.heroSymbol,
            tint: presenter.heroTint,
            headline: presenter.headline,
            subtitle: presenter.heroSubtitle,
            eventsToday: entry.eventsToday,
            expensiveChip: presenter.expensiveChip,
            constrainedChip: presenter.constrainedChip
        )
    }
}

private struct MiniChip: View {
    let model: FlagChip.Model
    init(_ model: FlagChip.Model) { self.model = model }
    var body: some View {
        Text(model.title)
            .font(.caption2.weight(.semibold))
            .capsuleTag(
                foreground: model.tint,
                background: model.tint.opacity(0.15),
                horizontalPadding: 8,
                verticalPadding: 4
            )
    }
}

// MARK: - Lock Screen accessories

private struct InlineWidgetView: View {
    let text: String
    let symbolName: String

    var body: some View {
        Label(text, systemImage: symbolName)
    }
}

extension InlineWidgetView {
    init(entry: NetworkEntry) {
        let presenter = NetworkSnapshotPresenter(snapshot: entry.snapshot)
        let parts = [
            entry.snapshot.primaryInterface?.label,
            presenter.statusChip.title,
            presenter.expensiveChip.title,
        ]
        self.init(
            text: parts.compactMap { $0 }.joined(separator: " · "),
            symbolName: presenter.heroSymbol
        )
    }
}

private struct CircularWidgetView: View {
    let symbolName: String

    var body: some View {
        Image(systemName: symbolName)
            .font(.title2)
            .widgetAccentable()
    }
}

extension CircularWidgetView {
    init(entry: NetworkEntry) {
        self.init(symbolName: NetworkSnapshotPresenter(snapshot: entry.snapshot).heroSymbol)
    }
}

private struct RectangularWidgetView: View {
    let headline: String
    let symbolName: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading) {
            Label(headline, systemImage: symbolName)
                .font(.headline).widgetAccentable()
            Text(subtitle)
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }
}

extension RectangularWidgetView {
    init(entry: NetworkEntry) {
        let presenter = NetworkSnapshotPresenter(snapshot: entry.snapshot)
        self.init(
            headline: presenter.headline,
            symbolName: presenter.heroSymbol,
            subtitle: presenter.heroSubtitle
        )
    }
}

// MARK: - Previews (fixtures for the composed families, literals for the small ones)

#Preview("Small · Wi-Fi") {
    SmallWidgetView(entry: NetworkEntry(date: .now, snapshot: .sampleWiFi, eventsToday: 14))
        .padding()
}

#Preview("Medium · Cellular") {
    MediumWidgetView(entry: NetworkEntry(date: .now, snapshot: .sampleCellularExpensive, eventsToday: 3))
        .padding()
}

#Preview("Inline") {
    InlineWidgetView(text: "Wi-Fi · Online · Low Cost", symbolName: "wifi")
}

#Preview("Circular") {
    CircularWidgetView(symbolName: "wifi")
}

#Preview("Rectangular") {
    RectangularWidgetView(headline: "Online", symbolName: "wifi", subtitle: "Wi-Fi · HomeNet-5G")
}
