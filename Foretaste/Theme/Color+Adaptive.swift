import SwiftUI
import UIKit

extension Color {
    /// A colour with separate light and dark values, plus darker/brighter
    /// variants for Increase Contrast, so every theme colour meets contrast
    /// guidelines without each view checking the settings itself.
    init(light: UInt32, dark: UInt32, highContrastLight: UInt32? = nil, highContrastDark: UInt32? = nil) {
        self.init(uiColor: UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            let isHighContrast = traits.accessibilityContrast == .high
            let hex: UInt32 = switch (isDark, isHighContrast) {
            case (false, false): light
            case (true, false): dark
            case (false, true): highContrastLight ?? light
            case (true, true): highContrastDark ?? dark
            }
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }

    /// Text on a filled accent button. Every theme's accent is dark in light
    /// mode and light in dark mode, so the text flips to stay readable
    /// (white on light accents was too faint in dark mode).
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x0B1A12)

    /// A fixed colour (same in light and dark), e.g. for the mascot artwork.
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
