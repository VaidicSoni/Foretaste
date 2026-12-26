import SwiftUI

/// The app's look: accent colour, the colour field behind headers, and the
/// type design. Every screen reads it from the environment, so changing the
/// theme in Settings restyles the whole app at once.
///
/// Verdict colours are deliberately NOT part of a theme: red always means
/// Avoid, whatever theme is chosen (see `Level.color`).
struct Theme: Equatable {
    let choice: ThemeChoice
    let accent: Color
    /// Three colours blended into the drifting background field.
    let field: [Color]
    let fontDesign: Font.Design
    /// The pot mascot's colours, so the logo follows the theme too.
    let mascot: MascotPalette

    static let `default` = ThemeChoice.garden.theme
}

/// The themes a person can pick in Settings.
nonisolated enum ThemeChoice: String, CaseIterable, Identifiable, Sendable {
    case garden, citrus, ocean, berry, graphite

    var id: String { rawValue }

    var title: String {
        switch self {
        case .garden: "Garden"
        case .citrus: "Citrus"
        case .ocean: "Ocean"
        case .berry: "Berry"
        case .graphite: "Graphite"
        }
    }

    @MainActor
    var theme: Theme {
        switch self {
        case .garden:
            Theme(choice: self, accent: Color(light: 0x1F8A4C, dark: 0x4CD68A),
                  field: [.green, .mint, .yellow], fontDesign: .rounded, mascot: .garden)
        case .citrus:
            Theme(choice: self, accent: Color(light: 0xC25E00, dark: 0xFFA947),
                  field: [.orange, .yellow, .pink], fontDesign: .rounded, mascot: .citrus)
        case .ocean:
            Theme(choice: self, accent: Color(light: 0x0A6FC2, dark: 0x5AB8FF),
                  // Plain system type: crisper and calmer than the rounded themes.
                  field: [.blue, .teal, .cyan], fontDesign: .default, mascot: .ocean)
        case .berry:
            Theme(choice: self, accent: Color(light: 0xA2337A, dark: 0xD983B5),
                  // Serif (New York) gives Berry a warmer, cookbook feel.
                  field: [.pink, .purple, .orange], fontDesign: .serif, mascot: .berry)
        case .graphite:
            Theme(choice: self, accent: Color(light: 0x3A3A3C, dark: 0xD1D1D6),
                  field: [.gray, .secondary, .gray], fontDesign: .default, mascot: .graphite)
        }
    }
}

/// Light, dark, or follow the system.
nonisolated enum AppearanceChoice: String, CaseIterable, Identifiable, Sendable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "Automatic"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

extension EnvironmentValues {
    @Entry var theme: Theme = .default
}
