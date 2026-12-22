import Foundation

/// What was read from a photo, before any safety decision is made.
///
/// Produced either by Apple Intelligence or by the rule-based fallback
/// parser. It only describes the food; the `SafetyEngine` decides what it
/// means for each person.
nonisolated struct ParsedFood: Codable, Hashable, Sendable {
    /// Product or dish name, as printed or a best guess.
    var name: String
    var source: FoodSource
    /// Each ingredient as printed, in the original language.
    var ingredients: [String]
    /// Lines like "Contains: milk, soy".
    var containsStatement: [String]
    /// Lines like "May contain traces of nuts".
    var mayContainStatement: [String]
    /// BCP-47 language code of the label, e.g. "fr".
    var detectedLanguage: String
    var nutrition: Nutrition?
    /// 0…1: how clearly the label could be read.
    var legibility: Double
    var reader: LabelReaderKind

    init(
        name: String,
        source: FoodSource = .packagedLabel,
        ingredients: [String],
        containsStatement: [String] = [],
        mayContainStatement: [String] = [],
        detectedLanguage: String = "en",
        nutrition: Nutrition? = nil,
        legibility: Double = 1,
        reader: LabelReaderKind = .rules
    ) {
        self.name = name
        self.source = source
        self.ingredients = ingredients
        self.containsStatement = containsStatement
        self.mayContainStatement = mayContainStatement
        self.detectedLanguage = detectedLanguage
        self.nutrition = nutrition
        self.legibility = legibility
        self.reader = reader
    }
}
