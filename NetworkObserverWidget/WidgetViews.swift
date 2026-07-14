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
    var presenter: NetworkSnapshotPresenter { .init(snapshot: entry.snapshot) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: presenter.heroSymbol)
                    .font(.title2)
                    .foregroundStyle(presenter.heroTint)
                Spacer()
                Text("\(entry.eventsToday)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(presenter.headline)
                .font(.title2.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(presenter.heroSubtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            HStack(spacing: 6) {
                MiniChip(presenter.statusChip)
                MiniChip(presenter.expensiveChip)
            }
        }
    }
}

private struct MediumWidgetView: View {
    let entry: NetworkEntry
    var presenter: NetworkSnapshotPresenter { .init(snapshot: entry.snapshot) }

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: presenter.heroSymbol)
                .font(.system(size: 40))
                .foregroundStyle(presenter.heroTint)
                .frame(width: 64)
            VStack(alignment: .leading, spacing: 6) {
                Text(presenter.headline)
                    .font(.title.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(presenter.heroSubtitle)
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                HStack(spacing: 6) {
                    MiniChip(presenter.expensiveChip)
                    MiniChip(presenter.constrainedChip)
                    Spacer()
                    Text("\(entry.eventsToday) events").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct MiniChip: View {
    let model: FlagChip.Model
    init(_ model: FlagChip.Model) { self.model = model }
    var body: some View {
        Text(model.title)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(model.tint.opacity(0.15), in: .capsule)
            .foregroundStyle(model.tint)
    }
}

// MARK: - Lock Screen accessories

private struct InlineWidgetView: View {
    let entry: NetworkEntry
    var presenter: NetworkSnapshotPresenter { .init(snapshot: entry.snapshot) }
    var body: some View {
        let parts = [entry.snapshot.primaryInterface?.label, presenter.statusChip.title, presenter.expensiveChip.title]
        Label(parts.compactMap { $0 }.joined(separator: " · "), systemImage: presenter.heroSymbol)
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
    var presenter: NetworkSnapshotPresenter { .init(snapshot: entry.snapshot) }
    var body: some View {
        VStack(alignment: .leading) {
            Label(presenter.headline, systemImage: presenter.heroSymbol)
                .font(.headline).widgetAccentable()
            Text(presenter.heroSubtitle)
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }
}
