import SwiftUI

/// History tab (handoff §5, frames 5–7): a reader over the app's own OSLog entries
/// with search, filter chips, a day-sectioned list, and a detail sheet.
struct HistoryView: View {
    @State private var store = LogStore()
    @State private var filter = LogFilter()
    @State private var selected: LogEvent?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterChips
                content
            }
            .navigationTitle("History")
            .searchable(text: $filter.query, prompt: "Search events")
            .toolbar { toolbar }
            .task { await store.load(filter: filter) }
            .onChange(of: filter.minLevel) { Task { await store.load(filter: filter) } }
            .onChange(of: filter.range) { Task { await store.load(filter: filter) } }
            .refreshable { await store.load(filter: filter) }
            .sheet(item: $selected) { event in
                EventDetailView(event: event)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    @ViewBuilder private var content: some View {
        if store.isLoading && store.events.isEmpty {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if sections.isEmpty {
            ContentUnavailableView(
                "No Events",
                systemImage: "clock",
                description: Text("Network changes you observe will appear here.")
            )
        } else {
            List {
                ForEach(sections, id: \.day) { section in
                    Section(Formatters.daySection(section.day)) {
                        ForEach(section.events) { event in
                            Button { selected = event } label: {
                                LogEntryRow(event: event, showMetadata: filter.showMetadata)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .listStyle(.plain)
        }
    }

    // MARK: Filter chips

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    ForEach(Severity.allCases.reversed(), id: \.self) { level in
                        Button {
                            filter.minLevel = level
                        } label: {
                            if level >= filter.minLevel {
                                Label(level.label.capitalized, systemImage: "checkmark")
                            } else {
                                Text(level.label.capitalized)
                            }
                        }
                    }
                } label: { chip(filter.minLevelTitle, active: true) }

                Menu {
                    Picker("Time range", selection: $filter.range) {
                        ForEach(LogFilter.TimeRange.allCases) { Text($0.title).tag($0) }
                    }
                } label: { chip(filter.range.title, active: false) }

                Button { filter.showMetadata.toggle() } label: {
                    chip("Metadata", active: filter.showMetadata)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private func chip(_ title: String, active: Bool) -> some View {
        HStack(spacing: 5) {
            Text(title).font(.caption.weight(.semibold))
            Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
        }
        .padding(.horizontal, 11).padding(.vertical, 6)
        .background(active ? Color.accentColor.opacity(0.15) : Color(.secondarySystemFill), in: .capsule)
        .foregroundStyle(active ? Color.accentColor : .primary)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            ShareLink(item: exportText) { Image(systemName: "square.and.arrow.up") }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Refresh", systemImage: "arrow.clockwise") {
                    Task { await store.load(filter: filter) }
                }
            } label: { Image(systemName: "ellipsis.circle") }
        }
    }

    // MARK: Derived

    private var filtered: [LogEvent] {
        let q = filter.query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.events }
        return store.events.filter {
            $0.message.lowercased().contains(q) || $0.category.lowercased().contains(q)
        }
    }

    private var sections: [(day: Date, events: [LogEvent])] {
        let groups = Dictionary(grouping: filtered) { Calendar.current.startOfDay(for: $0.date) }
        return groups.keys.sorted(by: >).map { (day: $0, events: groups[$0]!) }
    }

    private var exportText: String {
        filtered.map { "\(Formatters.logTime.string(from: $0.date)) \($0.severity.label) \($0.category): \($0.message)" }
            .joined(separator: "\n")
    }
}
