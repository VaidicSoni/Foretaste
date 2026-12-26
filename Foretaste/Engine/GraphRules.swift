import Foundation

// Rules attached to an ingredient concept. Each one cites the guideline it
// came from (`source`) so the reasoning can be shown, not just asserted.
// These tiny types live together because they share one shape.

/// A food–medication interaction, e.g. kale + warfarin.
nonisolated struct MedicationRule: Codable, Hashable, Sendable {
    var medication: String
    var level: Level
    var reason: String
    var source: String
}

/// A food–condition rule, e.g. aspartame + PKU.
nonisolated struct ConditionRule: Codable, Hashable, Sendable {
    var condition: String
    var level: Level
    var reason: String
    var source: String
}

/// A rule that applies only at one life stage, e.g. honey for infants.
nonisolated struct LifeStageRule: Codable, Hashable, Sendable {
    var lifeStage: LifeStage
    var level: Level
    var reason: String
    var source: String
}

/// A nutrient–condition rule, e.g. high sodium + high blood pressure. Applies
/// only when a nutrition panel was scanned and the amount is high
/// (see `NutrientThresholds`).
nonisolated struct NutrientRule: Codable, Hashable, Sendable {
    var nutrient: Nutrient
    var condition: String
    var level: Level
    var reason: String
    var source: String
}
