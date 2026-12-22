import SwiftUI

/// Shows a short logo intro on launch, onboarding once, then the main tabs, and applies the chosen theme
/// and appearance to everything below it.
struct RootView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @AppStorage("theme") private var themeChoice = ThemeChoice.garden
    @AppStorage("appearance") private var appearance = AppearanceChoice.system
    @State private var startWithDemo = false
    /// The short logo intro, shown once per launch.
    @State private var showsIntro = true

    var body: some View {
        let theme = themeChoice.theme
        Group {
            if hasOnboarded {
                MainTabView(startWithDemo: $startWithDemo)
            } else {
                OnboardingView { choseDemo in
                    startWithDemo = choseDemo
                    hasOnboarded = true
                }
            }
        }
        .overlay {
            if showsIntro {
                IntroView {
                    withAnimation(.easeOut(duration: 0.35)) { showsIntro = false }
                }
                .transition(.opacity)
            }
        }
        .environment(\.theme, theme)
        .tint(theme.accent)
        .fontDesign(theme.fontDesign)
        .preferredColorScheme(appearance.colorScheme)
    }
}
