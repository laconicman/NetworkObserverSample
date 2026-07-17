import SwiftUI

/// The hero of the Status tab: interface symbol, Connected/Offline, subtitle, the
/// live "Observing" pill, and the canonical flag-chip row (handoff §4, frames 1–4).
/// Stores exactly the values it renders (Course 3.2) — not the presenter.
struct StatusHeroCard: View {
    let symbolName: String
    let tint: Color
    let headline: String
    let subtitle: String
    let chips: [FlagChip.Model]
    let isObserving: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: symbolName)
                    .font(.title)
                    .foregroundStyle(tint)
                    .frame(width: 52, height: 52)
                    .background(tint.opacity(0.15), in: .circle)
                    .contentTransition(.symbolEffect(.replace))

                VStack(alignment: .leading, spacing: 2) {
                    Text(headline).font(.title2.bold())
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                // Same view, shown/hidden without branching (Course 4.2/4.3):
                // structural identity survives, and the hero keeps one stable
                // layout — headline and subtitle no longer reflow on start/stop.
                ObservingPill()
                    .opacity(isObserving ? 1 : 0)
                    .accessibilityHidden(!isObserving)
            }

            HStack(spacing: 8) {
                ForEach(chips) { FlagChip(model: $0) }
            }
        }
        .padding(.vertical, 6)
        .animation(.default, value: symbolName)
    }
}

extension StatusHeroCard {
    /// Bridges from the presenter at the call site (Course 3.4): the parent stays
    /// terse, the view stays decoupled, and the memberwise init survives for
    /// previews and reuse.
    init(presenter: NetworkSnapshotPresenter, isObserving: Bool) {
        self.init(
            symbolName: presenter.heroSymbol,
            tint: presenter.heroTint,
            headline: presenter.headline,
            subtitle: presenter.heroSubtitle,
            chips: presenter.chips,
            isObserving: isObserving
        )
    }
}

#Preview("Observing · Wi-Fi") {
    List {
        StatusHeroCard(presenter: .init(snapshot: .sampleWiFi), isObserving: true)
    }
}

#Preview("Cellular · Expensive") {
    List {
        StatusHeroCard(presenter: .init(snapshot: .sampleCellularExpensive), isObserving: true)
    }
}

#Preview("Offline · idle") {
    List {
        StatusHeroCard(presenter: .init(snapshot: .sampleOffline), isObserving: false)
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
        .capsuleTag(.green)
        .onAppear { pulse = true }
        .accessibilityElement(children: .combine)
    }
}
