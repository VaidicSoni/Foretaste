import Foundation

/// When an amount on a nutrition panel counts as "high".
///
/// Two published yardsticks, one for each kind of panel:
/// - Per serving (US): 20% of the Daily Value or more is high (FDA).
/// - Per 100 g (Europe): the UK front-of-pack "high" (red) limits, which
///   are set per 100 g because European panels don't use servings.
nonisolated enum NutrientThresholds {
    static let highPercentDailyValue = 20.0

    static let perServingSource = "U.S. FDA – How to Understand and Use the Nutrition Facts Label (20% DV or more is high)"
    static let per100Source = "UK Department of Health and Food Standards Agency – Front of Pack Nutrition Labelling Guidance (high per 100 g)"

    /// UK "high" limits per 100 g of food. Potassium has none.
    static func highPer100(_ nutrient: Nutrient) -> Double? {
        switch nutrient {
        case .totalFat: 17.5
        case .saturatedFat: 5
        case .totalSugars, .addedSugars: 22.5
        // 1.5 g of salt, as sodium.
        case .sodium: 600
        default: nil
        }
    }

    static func isHigh(_ reading: NutrientAmount, basis: Nutrition.Basis) -> Bool {
        switch basis {
        case .perServing:
            guard let percent = reading.percentDailyValue else { return false }
            return percent >= highPercentDailyValue
        case .per100:
            guard let amount = reading.amount, let limit = highPer100(reading.nutrient) else { return false }
            return amount > limit
        }
    }

    static func source(for basis: Nutrition.Basis) -> String {
        basis == .perServing ? perServingSource : per100Source
    }

    /// "890 mg per serving, 39% of the Daily Value." / "1.8 g of salt per 100 g."
    static func describe(_ reading: NutrientAmount, basis: Nutrition.Basis) -> String {
        let percent = reading.percentDailyValue.map { "\($0.formatted(.number.precision(.fractionLength(0))))% of the Daily Value" }
        switch basis {
        case .perServing:
            return switch (reading.amountText, percent) {
            case let (amount?, percent?): "This food has \(amount) per serving, \(percent)."
            case let (amount?, nil): "This food has \(amount) per serving."
            case let (nil, percent?): "One serving gives \(percent)."
            case (nil, nil): ""
            }
        case .per100:
            guard let amount = reading.amountText else { return "" }
            if reading.isFromSalt, let sodium = reading.amount {
                let salt = (sodium / 400).formatted(.number.precision(.fractionLength(0...1)))
                return "This food has \(salt) g of salt per 100 g (about \(amount) of sodium)."
            }
            return "This food has \(amount) per 100 g."
        }
    }
}
