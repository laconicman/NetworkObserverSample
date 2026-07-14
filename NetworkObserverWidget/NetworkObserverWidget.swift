import ActivityKit
import SwiftUI
import WidgetKit

struct NetworkObserverWidget: Widget {
    let kind = "NetworkObserverWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            NetworkObserverWidgetEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Network Observer")
        .description("Current connectivity at a glance.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryInline, .accessoryCircular, .accessoryRectangular,
        ])
    }
}

/// The Live Activity: Lock Screen banner + Dynamic Island, rendered through the
/// same shared presenter as the app hero and the widgets.
struct NetworkActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NetworkActivityAttributes.self) { context in
            NetworkActivityLockScreenView(presenter: .init(snapshot: context.state.snapshot))
        } dynamicIsland: { context in
            let presenter = NetworkSnapshotPresenter(snapshot: context.state.snapshot)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: presenter.heroSymbol)
                        .font(.title2)
                        .foregroundStyle(presenter.heroTint)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(presenter.headline).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(presenter.heroSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: presenter.heroSymbol)
                    .foregroundStyle(presenter.heroTint)
            } compactTrailing: {
                Circle()
                    .fill(presenter.heroTint)
                    .frame(width: 9, height: 9)
            } minimal: {
                Image(systemName: presenter.heroSymbol)
                    .foregroundStyle(presenter.heroTint)
            }
        }
    }
}

@main
struct NetworkObserverWidgetBundle: WidgetBundle {
    var body: some Widget {
        NetworkObserverWidget()
        NetworkActivityWidget()
    }
}
