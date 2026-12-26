import Foundation
import FoundationModels

/// What the on-device model fills in from a nutrition panel.
///
/// Amounts are copied as printed text, not numbers: the code parses them
/// and checks each one appears in the table Vision read, so a number the
/// model made up or took from the wrong row is dropped.
@Generable
nonisolated struct GeneratedNutrition {
    @Guide(description: "True if the amounts used are per 100 g or 100 ml, false if per serving")
    var isPer100: Bool

    @Guide(description: "The serving size exactly as printed, or empty")
    var servingSize: String

    @Guide(description: "One entry for each of these nutrients that is printed on the panel")
    var rows: [GeneratedNutrientRow]
}

@Generable
nonisolated struct GeneratedNutrientRow {
    var nutrient: GeneratedNutrientName

    @Guide(description: "The amount exactly as printed in the chosen column, with its unit, like '890mg' or '3,1 g'")
    var amount: String

    @Guide(description: "The % Daily Value exactly as printed on the same row, like '39%', or empty")
    var percentDailyValue: String
}

@Generable
nonisolated enum GeneratedNutrientName {
    case calories
    case totalFat
    case saturatedFat
    case sodium
    /// European panels list salt instead of sodium.
    case salt
    case totalCarbohydrate
    case totalSugars
    case addedSugars
    case protein
    case potassium
}
