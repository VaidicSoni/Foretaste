import AppIntents
import SwiftData

/// Checks typed or pasted ingredient text for the saved household, without
/// opening the app — e.g. from Siri, or a shortcut that reads a website's
/// ingredient list. The same rule-based engine decides; no model, no network.
struct CheckIngredientsIntent: AppIntent {
    static let title: LocalizedStringResource = "Check Ingredients"
    static let description = IntentDescription(
        "Checks an ingredient list for everyone in your household, on this device."
    )
    static var supportedModes: IntentModes { .background }

    @Parameter(title: "Ingredients", description: "The ingredient list, in any supported language.")
    var ingredients: String

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let graph = try IngredientGraph.loadBundled()
        let container = try ModelContainer(for: Person.self, ScanRecord.self)
        let household = try container.mainContext
            .fetch(FetchDescriptor<Person>(sortBy: [SortDescriptor(\.sortIndex)]))
            .map(\.profile)

        guard !household.isEmpty else {
            let message = "Add the people you cook for in Foretaste first."
            return .result(value: message, dialog: "\(message)")
        }

        let food = ParsedFood(name: "These ingredients", ingredients: [ingredients])
        let assessment = SafetyEngine(graph: graph)
            .evaluate(food, for: household, ocr: OCRResult(plainText: ingredients))
        let summary = Self.summary(of: assessment)
        return .result(value: summary, dialog: "\(summary)")
    }

    /// "Maya: Avoid (Peanut). Dad: No listed concerns. Always double-check the label."
    static func summary(of assessment: SafetyAssessment) -> String {
        let lines = assessment.verdictsBySeverity.map { verdict -> String in
            let reasons = verdict.findings.prefix(2).map(\.title)
            let detail = reasons.isEmpty ? "" : " (\(reasons.joined(separator: ", ")))"
            return "\(verdict.person.name): \(verdict.headline)\(detail)."
        }
        return (lines + ["Always double-check the label."]).joined(separator: " ")
    }
}
