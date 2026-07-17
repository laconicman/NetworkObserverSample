import SwiftUI

/// A dense History row (handoff §5, frame 5): severity dot, message, and a monospaced
/// metadata line `HH:mm:ss.SSS · LEVEL · subsystem · category`.
struct LogEntryRow: View {
    let event: LogEvent
    let showMetadata: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Circle()
                .fill(event.severity.color)
                .frame(width: 8, height: 8)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 3) {
                Text(event.message)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                if showMetadata {
                    Text(event.metadataLine)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.tertiary)
                .padding(.top, 4)
        }
        .padding(.vertical, 2)
        .contentShape(.rect)
    }
}

#Preview {
    List {
        LogEntryRow(event: .sample, showMetadata: true)
        LogEntryRow(event: .sample, showMetadata: false)
    }
    .listStyle(.plain)
}
