import SwiftUI
import CoreHaptics

/// A tap pattern per level so the answer can be felt as well as seen:
/// one soft tap (no listed concerns), two (unverified / caution), three
/// strong taps (avoid).
struct LevelHaptics: ViewModifier {
    let level: Level
    let trigger: String

    @AppStorage(AccessibilityPreferences.hapticsKey) private var isEnabled = true
    @State private var engine: CHHapticEngine?

    func body(content: Content) -> some View {
        content
            .task(id: trigger) {
                guard isEnabled else { return }
                play()
            }
    }

    private func play() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        let (count, intensity, sharpness): (Int, Float, Float) = switch level {
        case .ok: (1, 0.5, 0.3)
        case .unverified, .caution: (2, 0.7, 0.5)
        case .avoid: (3, 1.0, 0.9)
        }
        let events = (0..<count).map { index in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
                ],
                relativeTime: Double(index) * 0.16
            )
        }
        do {
            let engine = try self.engine ?? CHHapticEngine()
            try engine.start()
            self.engine = engine
            let player = try engine.makePlayer(with: CHHapticPattern(events: events, parameters: []))
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Haptics are a bonus; the result is always shown and spoken too.
        }
    }
}

extension View {
    /// Plays the level's tap pattern once per `trigger`.
    func levelHaptics(_ level: Level, trigger: String) -> some View {
        modifier(LevelHaptics(level: level, trigger: trigger))
    }
}
