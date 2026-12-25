import CoreGraphics
import Foundation
import Testing
@testable import Foretaste

/// Typed or pasted ingredients go through the same engine as photos, and
/// a shared result keeps the "double-check" reminder.
@Suite("Typed ingredients and sharing")
@MainActor
struct TypedIngredientsTests {
    let pipeline = ScanPipeline(
        graph: TestSupport.graph,
        dishes: DishCatalog.loadBundled(from: Bundle(for: Person.self))
    )
    let maya = PersonProfile(id: "maya", name: "Maya", lifeStage: .child,
                             allergies: [AllergyEntry(conceptID: "peanut", severity: .severe)])
    let dad = PersonProfile(id: "dad", name: "Dad", medications: ["warfarin"])

    /// A 1×1 stand-in for the drawn card; the engine never looks at it.
    private var blankImage: CGImage {
        get throws {
            let context = try #require(CGContext(
                data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ))
            return try #require(context.makeImage())
        }
    }

    @Test func mayContainInTypedTextStillCounts() throws {
        let result = pipeline.check(
            typed: "Rolled oats, honey, sea salt. May contain peanuts.",
            name: "", people: [maya, dad], image: try blankImage
        )
        #expect(result.readMethod == .typed)
        #expect(result.assessment.food.name == "Typed ingredients")
        #expect(result.assessment.verdicts.first { $0.person.id == "maya" }?.level == .avoid)
        #expect(result.assessment.verdicts.first { $0.person.id == "dad" }?.level == .ok)
    }

    @Test func typedTextSplitsAtSentenceEnds() {
        #expect(ScanPipeline.sentences(in: "Oats, salt. May contain nuts.\nContains: milk") ==
                ["Oats, salt", "May contain nuts", "Contains: milk"])
        #expect(ScanPipeline.sentences(in: "Cocoa 1.5%, sugar") == ["Cocoa 1.5%, sugar"])
    }

    @Test func saltIsNotPartOfTheWarning() throws {
        let result = pipeline.check(
            typed: "Wheat flour, sugar, salt. May contain tree nuts.",
            name: "", people: [maya], image: try blankImage
        )
        let warning = result.assessment.items.first { $0.text.localizedCaseInsensitiveContains("tree nuts") }
        #expect(warning?.text.localizedCaseInsensitiveContains("salt") == false)
    }

    @Test func typedNameIsKept() throws {
        let result = pipeline.check(typed: "Kale, sea salt", name: "  Kale chips ", people: [dad], image: try blankImage)
        #expect(result.assessment.food.name == "Kale chips")
        #expect(result.assessment.verdicts.first?.level == .caution)
    }

    @Test func sharedTextListsReasonsAndNeverSaysSafe() throws {
        let result = pipeline.check(typed: "Wheat flour, peanuts, sugar", name: "Cookies",
                                    people: [maya, dad], image: try blankImage)
        let text = ResultViewModel(result: result, useAI: false).shareText
        #expect(text.hasPrefix("Cookies"))
        #expect(text.contains("Maya: \(Level.avoid.title)"))
        #expect(text.contains("Peanut"))
        #expect(text.hasSuffix("Always double-check the label."))
        #expect(!text.localizedCaseInsensitiveContains("safe"))
    }
}
