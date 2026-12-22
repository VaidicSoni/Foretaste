import Foundation
import Testing
@testable import Foretaste

@Suite("Siri ingredient check")
@MainActor
struct CheckIngredientsIntentTests {
    let maya = PersonProfile(id: "maya", name: "Maya", allergies: [AllergyEntry(conceptID: "peanut", severity: .severe)])
    let dad = PersonProfile(id: "dad", name: "Dad")

    private func summary(for text: String) -> String {
        let food = ParsedFood(name: "These ingredients", ingredients: [text])
        let assessment = SafetyEngine(graph: TestSupport.graph)
            .evaluate(food, for: [dad, maya], ocr: OCRResult(plainText: text))
        return CheckIngredientsIntent.summary(of: assessment)
    }

    @Test func mostSeriousPersonIsSpokenFirstWithReason() {
        let spoken = summary(for: "Wheat flour, sugar, peanuts, salt")
        #expect(spoken.hasPrefix("Maya: Avoid"))
        #expect(spoken.contains("Dad:"))
    }

    @Test func alwaysEndsWithTheReminderAndNeverSaysSafe() {
        let spoken = summary(for: "Water, salt")
        #expect(spoken.hasSuffix("Always double-check the label."))
        #expect(!spoken.localizedCaseInsensitiveContains("safe"))
    }
}
