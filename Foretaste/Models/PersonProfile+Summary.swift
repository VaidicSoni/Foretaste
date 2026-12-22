import Foundation

extension PersonProfile {
    /// "Child · Peanut (severe) · Warfarin" — what Foretaste checks for them.
    func needsSummary(graph: IngredientGraph) -> String {
        var parts: [String] = []
        if lifeStage != .adult { parts.append(lifeStage.title) }
        parts += allergies.compactMap { entry in
            graph.concept(entry.conceptID).map { "\($0.name) (\(entry.severity.title.lowercased()))" }
        }
        parts += conditions.compactMap { graph.condition($0)?.name }
        parts += medications.compactMap { graph.medication($0)?.name }
        parts += diets.compactMap { graph.diet($0)?.name }
        return parts.isEmpty ? "Nothing to check yet" : parts.joined(separator: " · ")
    }
}
