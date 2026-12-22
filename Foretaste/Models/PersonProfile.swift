import Foundation

/// An immutable snapshot of a `Person`.
///
/// SwiftData models are tied to their context, so the safety engine works on
/// these plain values instead. That keeps the engine pure, `Sendable`, and
/// easy to unit test without a database.
nonisolated struct PersonProfile: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var name: String
    var avatar: String
    var lifeStage: LifeStage
    var allergies: [AllergyEntry]
    var conditions: [String]
    var medications: [String]
    var diets: [String]

    init(
        id: String = UUID().uuidString,
        name: String,
        avatar: String = "🙂",
        lifeStage: LifeStage = .adult,
        allergies: [AllergyEntry] = [],
        conditions: [String] = [],
        medications: [String] = [],
        diets: [String] = []
    ) {
        self.id = id
        self.name = name
        self.avatar = avatar
        self.lifeStage = lifeStage
        self.allergies = allergies
        self.conditions = conditions
        self.medications = medications
        self.diets = diets
    }

    /// True when anything on the profile could make a food a concern.
    /// An unrecognized ingredient only matters for people with needs to check.
    var hasDietaryNeeds: Bool {
        !allergies.isEmpty || !conditions.isEmpty || !medications.isEmpty || !diets.isEmpty
            || lifeStage == .infant || lifeStage == .child || lifeStage == .pregnant
    }
}
