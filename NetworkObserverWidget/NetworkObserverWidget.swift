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

@main
struct NetworkObserverWidgetBundle: WidgetBundle {
    var body: some Widget {
        NetworkObserverWidget()
    }
}
