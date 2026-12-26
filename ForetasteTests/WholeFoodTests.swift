import Foundation
import Testing
@testable import Foretaste

/// A single plain food (an apple, an egg) has no hidden ingredients, so it
/// is checked as itself instead of being "unverified" like a bakery item.
@Suite("Whole foods")
struct WholeFoodTests {
    let engine = SafetyEngine(graph: TestSupport.graph)
    let maya = PersonProfile(id: "maya", name: "Maya", lifeStage: .child,
                             allergies: [AllergyEntry(conceptID: "peanut", severity: .severe)])
    let dad = PersonProfile(id: "dad", name: "Dad", medications: ["warfarin"])

    private func assess(_ ingredients: [String], for people: [PersonProfile]) -> SafetyAssessment {
        let food = ParsedFood(name: "Food", source: .wholeFood, ingredients: ingredients, reader: .model)
        return engine.evaluate(food, for: people, ocr: .empty)
    }

    @Test func anAppleHasNoListedConcerns() {
        let assessment = assess(["apple"], for: [maya, dad])
        #expect(assessment.notices.isEmpty)
        #expect(assessment.verdicts.allSatisfy { $0.level == .ok })
        #expect(assessment.items.first?.statement == .ingredient)
    }

    @Test func aWholeFoodIsStillCheckedAgainstAllergies() {
        let eggAllergy = PersonProfile(name: "Sam", allergies: [AllergyEntry(conceptID: "egg", severity: .avoid)])
        #expect(assess(["egg"], for: [eggAllergy]).verdicts.first?.level == .avoid)
    }

    @Test func mixedOrUnknownFoodStaysAGuess() {
        let mixed = assess(["apple", "caramel"], for: [maya])
        #expect(mixed.food.source == .unlabeledFood)
        #expect(mixed.verdicts.first?.level == .unverified)
        let unknown = assess(["quinzonite fruit"], for: [maya])
        #expect(unknown.food.source == .unlabeledFood)
    }

    @Test func classifierLabelsBecomeAWholeFoodWithoutAI() {
        let pipeline = ScanPipeline(graph: TestSupport.graph, dishes: DishCatalog(dishes: []))
        #expect(pipeline.wholeFood(from: ["banana", "food"])?.source == .wholeFood)
        #expect(pipeline.wholeFood(from: ["food", "tableware"]) == nil)
    }
}
