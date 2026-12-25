import SwiftUI

/// Theme swatches, light/dark choice, and whether the app icon follows the theme.
struct AppearanceSection: View {
    @AppStorage("theme") private var themeChoice = ThemeChoice.garden
    @AppStorage("appearance") private var appearance = AppearanceChoice.system
    @AppStorage(AppIconSwitcher.matchesThemeKey) private var iconMatchesTheme = false

    var body: some View {
        Section("Appearance") {
            // Wraps at large text sizes instead of hiding themes off-screen.
            FlowLayout(spacing: 14) {
                ForEach(ThemeChoice.allCases) { choice in
                    swatch(for: choice)
                }
            }
            .padding(.vertical, 6)

            Picker("Appearance", selection: $appearance) {
                ForEach(AppearanceChoice.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }
            .pickerStyle(.segmented)

            if UIApplication.shared.supportsAlternateIcons {
                Toggle(isOn: $iconMatchesTheme) {
                    Label("App icon matches theme", systemImage: "app.badge")
                }
            }
        }
        .task(id: "\(themeChoice.rawValue)-\(iconMatchesTheme)") {
            await AppIconSwitcher.apply(themeChoice, matching: iconMatchesTheme)
        }
    }

    private func swatch(for choice: ThemeChoice) -> some View {
        let theme = choice.theme
        let isSelected = choice == themeChoice
        return Button {
            withAnimation(.smooth) { themeChoice = choice }
        } label: {
            VStack(spacing: 6) {
                Circle()
                    .fill(
                        AngularGradient(colors: [theme.accent] + theme.field + [theme.accent], center: .center)
                    )
                    .frame(width: 48, height: 48)
                    .overlay {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                                .shadow(radius: 2)
                        }
                    }
                    .overlay(Circle().strokeBorder(isSelected ? theme.accent : .clear, lineWidth: 3).padding(-5))
                Text(choice.title)
                    .font(.caption.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(choice.title) theme")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
