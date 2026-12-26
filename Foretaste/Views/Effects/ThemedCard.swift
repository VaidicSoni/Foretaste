import SwiftUI

/// A card surface lightly tinted with the theme's colour, with a hairline
/// edge in the same colour. Enough to make a theme change visible on every
/// card without competing with the verdict colours, which stay untinted.
struct ThemedCard<S: InsettableShape>: ViewModifier {
    let shape: S

    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background {
                shape
                    .fill(.regularMaterial)
                    .overlay(shape.fill(theme.accent.opacity(tintOpacity)))
                    .overlay(shape.strokeBorder(theme.accent.opacity(colorScheme == .dark ? 0.30 : 0.20), lineWidth: 1))
            }
    }

    /// Lighter with Reduce Transparency, so text on the card stays crisp.
    private var tintOpacity: Double {
        let base = colorScheme == .dark ? 0.12 : 0.07
        return reduceTransparency ? base / 2 : base
    }
}

extension View {
    /// A theme-tinted card background in the given shape.
    func themedCard(_ shape: some InsettableShape) -> some View {
        modifier(ThemedCard(shape: shape))
    }

    /// A theme-tinted rounded-rectangle card.
    func themedCard(cornerRadius: CGFloat) -> some View {
        modifier(ThemedCard(shape: RoundedRectangle(cornerRadius: cornerRadius)))
    }
}
