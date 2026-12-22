import Foundation

/// The engine's answer for one person: an overall level plus every reason.
nonisolated struct PersonVerdict: Hashable, Identifiable, Sendable {
    var person: PersonProfile
    var level: Level
    /// Most serious first.
    var findings: [Finding]

    var id: String { person.id }

    /// The headline shown on the result card. Never "safe".
    var headline: String {
        level == .ok ? "No listed concerns found" : level.title
    }
}
