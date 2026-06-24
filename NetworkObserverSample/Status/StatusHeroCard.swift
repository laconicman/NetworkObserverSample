import SwiftUI

/// The hero of the Status tab: interface symbol, Connected/Offline, subtitle, the
/// live "Observing" pill, and the canonical flag-chip row (handoff §4, frames 1–4).
struct StatusHeroCard: View {
    let presenter: NetworkSnapshotPresenter
    let isObserving: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: presenter.heroSymbol)
                    .font(.title)
                    .foregroundStyle(presenter.heroTint)
                    .frame(width: 52, height: 52)
                    .background(presenter.heroTint.opacity(0.15), in: .circle)
                    .contentTransition(.symbolEffect(.replace))

                VStack(alignment: .leading, spacing: 2) {
                    Text(presenter.headline).font(.title2.bold())
                    Text(presenter.heroSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                if isObserving { ObservingPill() }
            }

            HStack(spacing: 8) {
                ForEach(presenter.chips) { FlagChip(model: $0) }
            }
        }
        .padding(.vertical, 6)
        .animation(.default, value: presenter.heroSymbol)
    }
}

/// Green dot + "Observing" with a gentle pulse while live.
private struct ObservingPill: View {
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(.green)
                .frame(width: 8, height: 8)
                .scaleEffect(pulse ? 1.0 : 0.6)
                .opacity(pulse ? 1.0 : 0.5)
                .animation(.easeInOut(duration: 1).repeatForever(autoreverses: true), value: pulse)
            Text("Observing").font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.green.opacity(0.15), in: .capsule)
        .foregroundStyle(.green)
        .onAppear { pulse = true }
        .accessibilityElement(children: .combine)
    }
}
