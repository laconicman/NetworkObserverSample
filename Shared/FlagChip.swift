import SwiftUI

/// A small capsule tag used on the Status hero and elsewhere (handoff §4).
struct FlagChip: View {
    struct Model: Identifiable, Equatable {
        var title: String
        var systemImage: String?
        var tint: Color

        /// Identity derives from the datum (Course 5.1–5.3; WWDC21 "Demystify
        /// SwiftUI"): within a chip row the title *is* the chip — "Online" stays
        /// "Online" across renders, "Online" → "Offline" is a new chip. A stored
        /// `UUID()` would mint a fresh identity every render (the presenter builds
        /// these arrays on the fly), churning `ForEach` and defeating `Equatable`.
        var id: String { title }
    }

    let model: Model

    var body: some View {
        Label {
            Text(model.title)
        } icon: {
            if let symbol = model.systemImage { Image(systemName: symbol) }
        }
        .labelStyle(.titleAndIcon)
        .font(.caption.weight(.semibold))
        .frame(maxWidth: .infinity)
        .capsuleTag(
            foreground: model.tint == .secondary ? Color.secondary : model.tint,
            background: model.tint.opacity(0.16),
            verticalPadding: 6
        )
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HStack(spacing: 8) {
        FlagChip(model: .init(title: "Online", systemImage: "checkmark.circle.fill", tint: .green))
        FlagChip(model: .init(title: "Expensive", systemImage: "dollarsign.circle.fill", tint: .orange))
        FlagChip(model: .init(title: "Unrestricted", systemImage: nil, tint: .secondary))
    }
    .padding()
}
