import SwiftUI

/// The one home for the capsule-tag look — padded content on a capsule fill
/// (Course 3.3: repeated modifier chains become a ViewModifier). Content keeps its
/// own font; callers supply colors. Metrics are canonical, not parameters — the
/// per-site variations they once preserved were drift, not design.
struct CapsuleTag: ViewModifier {
    var foreground: Color
    var background: Color

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(background, in: .capsule)
            .foregroundStyle(foreground)
    }
}

extension View {
    func capsuleTag(foreground: Color, background: Color) -> some View {
        modifier(CapsuleTag(foreground: foreground, background: background))
    }

    /// The common tinted form: `tint` foreground on a 15 % `tint` fill.
    func capsuleTag(_ tint: Color) -> some View {
        capsuleTag(foreground: tint, background: tint.opacity(0.15))
    }
}
