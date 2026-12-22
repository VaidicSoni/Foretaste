import SwiftUI

extension Level {
    /// Colour is always paired with an icon and a word, never used alone.
    ///
    /// Fixed across themes (red always means Avoid), with darker shades in
    /// light mode so coloured text passes contrast checks on white, and
    /// stronger shades again when Increase Contrast is on.
    var color: Color {
        switch self {
        case .ok: Color(light: 0x1E7B3A, dark: 0x30D158, highContrastLight: 0x135C2A, highContrastDark: 0x6BE38A)
        case .unverified: Color(light: 0x636366, dark: 0xAEAEB2, highContrastLight: 0x3A3A3C, highContrastDark: 0xD8D8DC)
        case .caution: Color(light: 0xB04F00, dark: 0xFF9F0A, highContrastLight: 0x873C00, highContrastDark: 0xFFBE5C)
        case .avoid: Color(light: 0xD70015, dark: 0xFF453A, highContrastLight: 0xA00010, highContrastDark: 0xFF7A70)
        }
    }

    /// Short instruction spoken and shown under the level.
    var guidance: String {
        switch self {
        case .ok: "Always double-check the label."
        case .unverified: "Couldn't verify. Ask before eating."
        case .caution: "Check the details before eating."
        case .avoid: "Don't eat this."
        }
    }
}

/// Icon + word for a level, e.g. ⛔ Avoid.
struct LevelBadge: View {
    let level: Level
    var compact = false
    /// Large type for Simple results and Assistive Access.
    var prominent = false

    var body: some View {
        Label(level.title, systemImage: level.symbolName)
            .font(font)
            .padding(.horizontal, compact ? 8 : prominent ? 16 : 10)
            .padding(.vertical, compact ? 4 : prominent ? 10 : 6)
            .foregroundStyle(level.color)
            .background(level.color.opacity(0.15), in: Capsule())
            // Read the word only; the symbol's own name ("Error") would confuse.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(level.title)
    }

    private var font: Font {
        if prominent { return .title.weight(.heavy) }
        return compact ? .footnote.weight(.semibold) : .subheadline.weight(.semibold)
    }
}

/// Shown on onboarding and at the bottom of every result.
struct DisclaimerFooter: View {
    var body: some View {
        Label {
            Text("Foretaste is an assistant, not medical advice. Always double-check the label.")
        } icon: {
            Image(systemName: "info.circle").accessibilityHidden(true)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 20))
    }
}
