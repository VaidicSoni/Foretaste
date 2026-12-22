import SwiftUI

/// The soft colour wash behind onboarding, the intro and the top of the
/// scan and result screens. Deliberately still: a moving background made
/// the home screen feel busy and was unreliable on some devices, and it
/// carries no information. Content sits on top.
struct BrandBackground: View {
    /// Tints the wash, e.g. by the most serious verdict on a result.
    /// Defaults to the theme's accent.
    var accent: Color?

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // Reduce Transparency: a quieter wash, so text over it stays crisp.
        let strength = reduceTransparency ? 0.5 : 1.0
        let lead = (accent ?? theme.accent).opacity((colorScheme == .dark ? 0.40 : 0.24) * strength)
        let field = theme.field.first?.opacity(0.18 * strength) ?? .clear
        LinearGradient(
            colors: [lead, field, .clear],
            startPoint: .topLeading,
            endPoint: .bottom
        )
        .background(Color(.systemBackground))
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
