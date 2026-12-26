import Foundation

/// What was read from a nutrition panel. Present only when a nutrition
/// photo was part of the scan; `amounts` is empty if it couldn't be read.
nonisolated struct Nutrition: Codable, Hashable, Sendable {
    nonisolated enum Basis: String, Codable, Sendable {
        /// US-style panels: amounts per serving, with % Daily Value.
        case perServing
        /// European-style panels: amounts per 100 g or 100 ml.
        case per100
    }

    var basis: Basis
    /// "1 cup (245g)", as printed, when found.
    var servingSize: String?
    var amounts: [NutrientAmount]
    var reader: LabelReaderKind = .rules

    var isReadable: Bool { !amounts.isEmpty }

    func amount(of nutrient: Nutrient) -> NutrientAmount? {
        amounts.first { $0.nutrient == nutrient }
    }

    /// Per-serving amounts printed without a % Daily Value get one worked
    /// out from the FDA Daily Value, so every reading is judged the same way.
    func withComputedDailyValues() -> Nutrition {
        guard basis == .perServing else { return self }
        var result = self
        for index in result.amounts.indices where result.amounts[index].percentDailyValue == nil {
            let reading = result.amounts[index]
            if let amount = reading.amount, let dailyValue = reading.nutrient.dailyValue {
                result.amounts[index].percentDailyValue = (amount / dailyValue * 100).rounded()
            }
        }
        return result
    }

    static let unreadable = Nutrition(basis: .perServing, amounts: [])
}
