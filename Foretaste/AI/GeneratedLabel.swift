import Foundation
import FoundationModels

/// What the on-device model fills in when it reads a food photo.
///
/// Deliberately has no "safe" / "avoid" field: the model only describes what
/// it sees. `LabelReader` converts this into a `ParsedFood` for the engine.
@Generable
nonisolated struct GeneratedLabel {
    @Guide(description: "The product's brand and name from the package, like 'Kirkland Signature Greek Yogurt', or the dish name. Never an ingredient. If no name is visible, a short description such as 'Greek yogurt'.")
    var name: String

    @Guide(description: "What the photo shows")
    var kind: GeneratedFoodKind

    @Guide(description: "Each ingredient exactly as printed, in the original language, sub-ingredients listed separately. For food with no label: its usual ingredients, in English.")
    var ingredients: [String]

    @Guide(description: "Allergens from a 'Contains' line, copied as printed. Empty if none.")
    var containsStatement: [String]

    @Guide(description: "Any 'may contain' or 'traces' warning, copied as printed. For food with no label: ingredients it sometimes has, in English.")
    var mayContainStatement: [String]

    @Guide(description: "Language code of the label text, like en, fr, de, ja")
    var languageCode: String

    @Guide(description: "How clearly the text could be read, from 0 to 1", .range(0...1))
    var legibility: Double
}

@Generable
nonisolated enum GeneratedFoodKind {
    /// A package with a printed ingredient list.
    case packagedLabel
    /// Food with no label: a bakery item, a plated dish.
    case unlabeledFood
    /// A restaurant menu.
    case menu
}
