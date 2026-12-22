import Foundation

/// UserDefaults keys for the accessibility options in Settings. Kept in one
/// place so the result screen, settings and Assistive Access agree.
nonisolated enum AccessibilityPreferences {
    /// Bigger verdicts with one plain instruction each; photo and label
    /// details move behind a button.
    static let simpleResultsKey = "simpleResults"
    /// Read every result aloud as soon as it appears (for people who don't
    /// use VoiceOver but find small text hard to read).
    static let autoReadKey = "autoReadResults"
    /// A distinct tap pattern per level when a result arrives.
    static let hapticsKey = "levelHaptics"
}
