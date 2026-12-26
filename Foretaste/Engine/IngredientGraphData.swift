import Foundation

/// The raw contents of `ingredient_graph.json`, exactly as decoded.
/// `IngredientGraph` builds fast lookup indexes on top of this.
nonisolated struct IngredientGraphData: Codable, Sendable {
    var version: Int
    var concepts: [Concept]
    var conditions: [CatalogItem]
    var medications: [CatalogItem]
    var diets: [CatalogItem]
    /// Condition rules that use the nutrition panel's numbers.
    var nutrientRules: [NutrientRule]
    /// "may contain" style phrases by language code.
    var mayContainPhrases: [String: [String]]
    /// "contains" style phrases by language code.
    var containsPhrases: [String: [String]]
    /// Words that start the ingredient list ("ingredients", "ingrédients"…),
    /// used by the rule-based parser when Apple Intelligence is unavailable.
    var ingredientHeaders: [String: [String]]
}
