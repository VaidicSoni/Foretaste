import SwiftUI

/// The grouped-list background with a faint wash of the theme colour at the
/// top, so History, Household and Settings change with the theme too.
/// Rows keep their normal (white or dark) cells for readability.
struct ThemedListBackground: ViewModifier {
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background {
                LinearGradient(
                    colors: [theme.accent.opacity(washOpacity), theme.accent.opacity(washOpacity / 3), .clear],
                    startPoint: .top,
                    endPoint: UnitPoint(x: 0.5, y: 0.55)
                )
                .background(Color(.systemGroupedBackground))
                .ignoresSafeArea()
                .accessibilityHidden(true)
            }
    }

    private var washOpacity: Double {
        let base = colorScheme == .dark ? 0.28 : 0.16
        return reduceTransparency ? base / 2 : base
    }
}

extension View {
    /// Applies the theme-washed grouped background to a List or Form.
    func themedListBackground() -> some View {
        modifier(ThemedListBackground())
    }
}
