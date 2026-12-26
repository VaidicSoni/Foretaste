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
    ///
    /// A printed % that doesn't fit its amount is replaced too. On a curved
    /// or small panel the % column can shift a row ("Includes 0g Added
    /// Sugars" picking up protein's 36%), while the amount is printed right
    /// next to its name and is far more reliable. 0 g can't be 36%.
    func withComputedDailyValues() -> Nutrition {
        guard basis == .perServing else { return self }
        var result = self
        for index in result.amounts.indices {
            let reading = result.amounts[index]
            guard let amount = reading.amount, let dailyValue = reading.nutrient.dailyValue else { continue }
            let expected = (amount / dailyValue * 100).rounded()
            if let printed = reading.percentDailyValue, Self.fits(printed: printed, expected: expected) { continue }
            result.amounts[index].percentDailyValue = expected
        }
        return result
    }

    /// Labels round both the amount and the %, so allow some slack: a few
    /// points, or a quarter of the value for larger amounts.
    static func fits(printed: Double, expected: Double) -> Bool {
        abs(printed - expected) <= max(3, expected * 0.25)
    }

    static let unreadable = Nutrition(basis: .perServing, amounts: [])
}
