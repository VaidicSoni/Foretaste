import UIKit

/// Swaps the Home Screen icon to match the chosen theme (the pot takes the
/// theme's colour). Opt-in, because iOS shows a short "icon changed" alert
/// each time, which would be surprising if it happened on every theme tap.
enum AppIconSwitcher {
    /// UserDefaults key for the Settings toggle.
    static let matchesThemeKey = "iconMatchesTheme"

    /// Asset-catalog icon name for a theme; nil means the primary (Garden) icon.
    static func iconName(for choice: ThemeChoice) -> String? {
        switch choice {
        case .garden: nil
        case .citrus: "AppIcon-Citrus"
        case .ocean: "AppIcon-Ocean"
        case .berry: "AppIcon-Berry"
        case .graphite: "AppIcon-Graphite"
        }
    }

    /// Applies the icon for `choice`, or the primary icon when matching is off.
    /// Does nothing where icons can't change (e.g. the iPad app on a Mac) or
    /// when the icon is already right, so no alert appears needlessly.
    static func apply(_ choice: ThemeChoice, matching: Bool) async {
        let application = UIApplication.shared
        guard application.supportsAlternateIcons else { return }
        let wanted = matching ? iconName(for: choice) : nil
        guard application.alternateIconName != wanted else { return }
        // A failure only means the icon stays as it was; nothing to recover.
        try? await application.setAlternateIconName(wanted)
    }
}
