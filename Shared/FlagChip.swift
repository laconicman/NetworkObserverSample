import SwiftUI

/// A small capsule tag used on the Status hero and elsewhere (handoff §4).
struct FlagChip: View {
    struct Model: Identifiable, Equatable {
        let id = UUID()
        var title: String
        var systemImage: String?
        var tint: Color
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
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(model.tint.opacity(0.16), in: .capsule)
        .foregroundStyle(model.tint == .secondary ? Color.secondary : model.tint)
        .accessibilityElement(children: .combine)
    }
}
