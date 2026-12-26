import Foundation

/// The rows of a drawn US-style "Nutrition Facts" panel.
struct DemoNutritionArt: Hashable {
    struct Row: Hashable {
        var name: String
        var amount: String
        /// "21%", or empty when the label prints none (total sugars, protein).
        var percent: String
        /// Sub-rows ("Saturated Fat", "Includes … Added Sugars") are indented.
        var isIndented = false
    }

    var servingSize: String
    var calories: String
    var rows: [Row]
}
