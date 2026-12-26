import Foundation

/// One line of a nutrition panel, e.g. "Sodium 890mg 39%".
nonisolated struct NutrientAmount: Codable, Hashable, Sendable {
    var nutrient: Nutrient
    /// In `nutrient.unit`, or nil when only a % Daily Value was printed.
    var amount: Double?
    /// As printed, or worked out from the FDA Daily Value for a per-serving amount.
    var percentDailyValue: Double?
    /// True when sodium was worked out from "Salt" (salt ÷ 2.5), as on
    /// European labels.
    var isFromSalt = false

    /// "890 mg", "12 g", "250 kcal".
    var amountText: String? {
        guard let amount else { return nil }
        let number = amount.formatted(.number.precision(.fractionLength(0...1)))
        return "\(number) \(nutrient.unit)"
    }
}
