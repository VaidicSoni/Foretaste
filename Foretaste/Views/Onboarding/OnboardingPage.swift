import SwiftUI

/// One onboarding page: a symbol (or the mascot), a title and a sentence.
struct OnboardingPage: View {
    let symbol: String
    let title: String
    let text: String
    /// Shows the Foretaste mascot instead of a symbol.
    var showsMascot = false
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if showsMascot {
                    PeekLogo()
                        .frame(width: 180, height: 180)
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 72))
                        .foregroundStyle(.tint)
                        .frame(width: 140, height: 140)
                        .glassEffect(.regular.tint(theme.accent.opacity(0.15)), in: .circle)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.largeTitle.weight(.bold))
                    .fontDesign(.rounded)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(text)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.primary.opacity(0.8))
            }
            .padding(32)
            .padding(.top, 40)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }
}
