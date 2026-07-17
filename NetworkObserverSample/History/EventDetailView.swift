import SwiftUI

/// The event detail sheet (handoff §5, frame 7): level pill + timestamp, the Trigger
/// card, the full state snapshot, and the log metadata.
struct EventDetailView: View {
    let event: LogEvent
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    group("Trigger") {
                        Text(event.message).font(.body)
                    }
                    if let snapshot = event.snapshot {
                        group("State snapshot") {
                            SnapshotRows(presenter: NetworkSnapshotPresenter(snapshot: snapshot))
                        }
                    }
                    group("Log metadata") {
                        kv("Subsystem", event.subsystem, mono: true)
                        Divider()
                        kv("Category · PID · TID", event.categoryLine, mono: true)
                    }
                }
                .padding()
            }
            .navigationTitle("Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(event.severity.label)
                .font(.caption.weight(.semibold).monospaced())
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(event.severity.color, in: .rect(cornerRadius: 8))
                .foregroundStyle(.white)
            Text(event.timestampText)
                .font(.callout.monospaced())
                .foregroundStyle(.secondary)
            Spacer()
        }
    }

    @ViewBuilder
    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption).foregroundStyle(.secondary)
                .padding(.leading, 4)
            VStack(alignment: .leading, spacing: 10) { content() }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 13))
        }
    }

    private func kv(_ key: String, _ value: String, mono: Bool = false) -> some View {
        HStack {
            Text(key)
            Spacer(minLength: 12)
            Text(value)
                .font(mono ? .callout.monospaced() : .callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}

/// The snapshot rows shown in the detail sheet, mirroring frame 7. Consumes only the
/// presenter's vocabulary — the presenter is built once, at the call site.
private struct SnapshotRows: View {
    let presenter: NetworkSnapshotPresenter

    var body: some View {
        row("Status", presenter.statusLabel)
        Divider()
        row("Interface", presenter.interfaceDetail)
        Divider()
        row("Expensive · Constrained", presenter.expensiveConstrainedText)
        Divider()
        row("IPv4 · IPv6 · DNS", presenter.ipSupportText)
        Divider()
        row("Local IP", presenter.localIPText, mono: true)
        Divider()
        row("SSID", presenter.ssidText)
    }

    private func row(_ key: String, _ value: String, mono: Bool = false) -> some View {
        HStack {
            Text(key)
            Spacer(minLength: 12)
            Text(value)
                .font(mono ? .callout.monospaced() : .callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    EventDetailView(event: .sample)
}
