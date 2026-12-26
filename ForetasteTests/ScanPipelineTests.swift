import CoreGraphics
import Foundation
import Testing
@testable import Foretaste

/// Runs the bundled demo labels through the real pipeline (rendering → Vision
/// OCR → rule-based reader → engine). These are the exact scans a judge will
/// see, so each one must give its expected verdict.
@Suite("Scan pipeline with demo labels", .serialized)
@MainActor
struct ScanPipelineTests {
    let pipeline = ScanPipeline(
        graph: TestSupport.graph,
        dishes: DishCatalog.loadBundled(from: Bundle(for: Person.self))
    )
    let maya = PersonProfile(id: "maya", name: "Maya", lifeStage: .child,
                             allergies: [AllergyEntry(conceptID: "peanut", severity: .severe)])
    let dad = PersonProfile(id: "dad", name: "Dad", medications: ["warfarin"])

    private func scan(_ sample: DemoSample, people: [PersonProfile]) async throws -> ScanResult {
        let image = try #require(sample.renderImage())
        return await pipeline.scan(image, people: people, useAI: false, dishHint: sample.dishHint)
    }

    private func level(_ result: ScanResult, _ person: PersonProfile) -> Level? {
        result.assessment.verdicts.first { $0.person.id == person.id }?.level
    }

    @Test func peanutShortbread() async throws {
        let result = try await scan(.peanutShortbread, people: [maya, dad])
        #expect(result.readMethod == .textRecognition)
        #expect(level(result, maya) == .avoid)
        #expect(level(result, dad) == .ok, "\(result.assessment.verdicts.last?.findings.map(\.title) ?? [])")

        // The peanut finding must point at a real place on the photo.
        let peanut = result.assessment.verdicts.first?.findings.first { $0.id == "allergy:peanut" }
        #expect(peanut?.boxes.isEmpty == false)
    }

    @Test func kaleChips() async throws {
        let result = try await scan(.kaleChips, people: [maya, dad])
        #expect(level(result, dad) == .caution)
        #expect(level(result, maya) == .ok, "\(result.assessment.unrecognizedItems.map(\.text))")
    }

    @Test func bakeryCookie() async throws {
        let result = try await scan(.bakeryCookie, people: [maya, dad])
        #expect(result.readMethod == .dishGuess)
        #expect(result.assessment.food.source == .unlabeledFood)
        #expect(level(result, maya) == .unverified)
        #expect(level(result, dad) == .unverified)
    }

    @Test func hazelnutChocolate() async throws {
        let result = try await scan(.hazelnutChocolate, people: [maya, dad])
        #expect(level(result, maya) == .avoid, "Severe allergy + 'may contain traces of peanuts'")
        #expect(level(result, dad) == .ok, "\(result.assessment.unrecognizedItems.map(\.text))")
    }

    @Test func riceCrackers() async throws {
        let result = try await scan(.riceCrackers, people: [maya, dad])
        #expect(level(result, maya) == .avoid)
        #expect(level(result, dad) == .ok, "\(result.assessment.unrecognizedItems.map(\.text)) / \(result.ocr.text)")
    }

    @Test func grapefruitSoda() async throws {
        let pku = PersonProfile(id: "pku", name: "Ben", conditions: ["pku"])
        let statin = PersonProfile(id: "statin", name: "Rosa", medications: ["statin_cyp3a4"])
        let result = try await scan(.grapefruitSoda, people: [pku, statin, dad])
        #expect(level(result, pku) == .avoid)
        #expect(level(result, statin) == .caution)
        #expect(level(result, dad) == .ok, "\(result.assessment.unrecognizedItems.map(\.text))")
    }

    @Test func everyDishIngredientIsRecognized() {
        let catalog = DishCatalog.loadBundled(from: Bundle(for: Person.self))
        #expect(!catalog.dishes.isEmpty)
        for dish in catalog.dishes {
            for ingredient in dish.likely + dish.possible {
                #expect(!TestSupport.graph.matches(in: ingredient).isEmpty, "\(dish.id): \(ingredient)")
            }
        }
    }
}

@Suite("Fallback parser")
struct FallbackParserTests {
    let parser = FallbackParser(graph: TestSupport.graph)

    @Test func findsIngredientsContainsAndMayContain() {
        let ocr = OCRResult(plainText: """
            Granola Bar
            INGREDIENTS: Rolled oats, honey,
            almonds, sea salt.
            CONTAINS: ALMONDS.
            May contain peanuts.
            Nutrition Facts
            Calories 190
            """)
        let food = parser.parse(ocr)
        #expect(food.ingredients == ["Rolled oats, honey, almonds, sea salt."])
        #expect(food.containsStatement == ["CONTAINS: ALMONDS."])
        #expect(food.mayContainStatement == ["May contain peanuts."])
        #expect(food.reader == .rules)
    }

    @Test func japaneseHeaderWithFullWidthColon() {
        let food = parser.parse(OCRResult(plainText: "原材料名：小麦粉、砂糖、落花生"))
        #expect(food.ingredients == ["小麦粉、砂糖、落花生"])
    }

    /// No header means the front of the pack, not a blurry photo.
    @Test func noHeaderIsReadAsPackageFront() {
        let food = parser.parse(OCRResult(plainText: "Peanut butter cups\nmilk chocolate", confidence: 1))
        #expect(food.source == .packageFront)
        #expect(food.legibility >= SafetyEngine.minimumLegibility)
        #expect(!food.ingredients.isEmpty)
    }
}
