import SwiftUI

/// The one home for the capsule-tag look — padded content on a capsule fill
/// (Course 3.3: repeated modifier chains become a ViewModifier). Content keeps its
/// own font; callers supply colors and, where a design differs, metrics.
struct CapsuleTag: ViewModifier {
    var foreground: Color
    var background: Color
    var horizontalPadding: CGFloat
    var verticalPadding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(background, in: .capsule)
            .foregroundStyle(foreground)
    }
}

extension View {
    func capsuleTag(
        foreground: Color,
        background: Color,
        horizontalPadding: CGFloat = 10,
        verticalPadding: CGFloat = 5
    ) -> some View {
        modifier(CapsuleTag(
            foreground: foreground,
            background: background,
            horizontalPadding: horizontalPadding,
            verticalPadding: verticalPadding
        ))
    }
}
