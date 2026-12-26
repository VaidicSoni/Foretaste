import Foundation

/// A nutrient Foretaste reads from a nutrition panel.
nonisolated enum Nutrient: String, Codable, CaseIterable, Hashable, Sendable {
    case calories
    case totalFat
    case saturatedFat
    case sodium
    case totalCarbohydrate
    case totalSugars
    case addedSugars
    case protein
    case potassium

    var title: String {
        switch self {
        case .calories: "Calories"
        case .totalFat: "Total fat"
        case .saturatedFat: "Saturated fat"
        case .sodium: "Sodium"
        case .totalCarbohydrate: "Carbohydrate"
        case .totalSugars: "Sugars"
        case .addedSugars: "Added sugars"
        case .protein: "Protein"
        case .potassium: "Potassium"
        }
    }

    /// The unit every amount is converted to.
    var unit: String {
        switch self {
        case .calories: "kcal"
        case .sodium, .potassium: "mg"
        default: "g"
        }
    }

    /// FDA Daily Value for adults and children 4 and over (21 CFR 101.9),
    /// used to work out "% Daily Value" when a label doesn't print it.
    /// Calories and total sugars have none.
    var dailyValue: Double? {
        switch self {
        case .calories, .totalSugars: nil
        case .totalFat: 78
        case .saturatedFat: 20
        case .sodium: 2300
        case .totalCarbohydrate: 275
        case .addedSugars: 50
        case .protein: 50
        case .potassium: 4700
        }
    }
}
