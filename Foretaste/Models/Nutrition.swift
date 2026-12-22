import Foundation

/// Per-serving nutrition values, only when a nutrition panel was visible.
nonisolated struct Nutrition: Codable, Hashable, Sendable {
    var servingSize: String
    var sodiumMg: Double?
    var potassiumMg: Double?
    var sugarG: Double?
    var carbsG: Double?
}
