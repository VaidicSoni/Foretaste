import Foundation
import Testing
@testable import Foretaste

/// Photos from real phones: coarse OCR confidence, package fronts, headers
/// mid-line and words hyphenated across lines.
@Suite("Real-world scans")
struct RealWorldScanTests {
    let parser = FallbackParser(graph: TestSupport.graph)
    let engine = SafetyEngine(graph: TestSupport.graph)
    let peanutAllergy = PersonProfile(id: "maya", name: "Maya",
                                      allergies: [AllergyEntry(conceptID: "peanut", severity: .severe)])

    private func noticeIDs(_ assessment: SafetyAssessment) -> Set<String> {
        Set(assessment.notices.map(\.id))
    }

    // MARK: Reading quality

    @Test func cleanLabelTextScoresHigh() throws {
        let score = try #require(ReadingQuality.score(of: [
            "Enriched flour (wheat flour, niacin, reduced iron), sugar, BHT, red 40, e322, vitamin d3, 2% or less of salt"
        ]))
        #expect(score >= 0.95)
    }

    @Test func garbledTextScoresLow() throws {
        let score = try #require(ReadingQuality.score(of: [
            "fl|our, su9ar, rnnrlk, s a l t, ch~ocolate, vgtbl"
        ]))
        #expect(score < SafetyEngine.minimumLegibility)
    }

    // MARK: Ingredient labels

    /// Vision's confidence is often a flat 0.5 even for sharp photos, and an
    /// unfamiliar ingredient must not make the whole label "hard to read".
    @Test func sharpLabelWithUnknownIngredientIsNotHardToRead() {
        let ocr = OCRResult(plainText: """
            INGREDIENTS: Sugar, wheat flour, quinzonite, salt,
            soy lecithin, natural flavor.
            """, confidence: 0.5)
        let food = parser.parse(ocr)
        let assessment = engine.evaluate(food, for: [peanutAllergy], ocr: ocr)
        #expect(food.source == .packagedLabel)
        #expect(!noticeIDs(assessment).contains("lowLegibility"))
    }

    @Test func blurryLabelIsStillHardToRead() {
        let ocr = OCRResult(plainText: """
            INGREDIENTS: su9ar, wh|at fl0ur, rnnrlk,
            s a l t, ~oy lecith1n
            """, confidence: 0.3)
        let food = parser.parse(ocr)
        let assessment = engine.evaluate(food, for: [peanutAllergy], ocr: ocr)
        #expect(noticeIDs(assessment).contains("lowLegibility"))
    }

    @Test func headerInTheMiddleOfALineIsFound() {
        let food = parser.parse(OCRResult(plainText: "Keep dry. INGREDIENTS: wheat flour, sugar, peanuts"))
        #expect(food.source == .packagedLabel)
        #expect(food.ingredients == ["wheat flour, sugar, peanuts"])
    }

    @Test func headerWordInsideAnotherWordIsIgnored() {
        // "ingredient" inside "Allergen…" text without a colon isn't a header.
        let food = parser.parse(OCRResult(plainText: "Made with simple ingredients\nPeanut butter"))
        #expect(food.source == .packageFront)
    }

    @Test func wordsHyphenatedAcrossLinesAreRejoined() {
        let food = parser.parse(OCRResult(plainText: """
            INGREDIENTS: Enriched flour (wheat flour, nia-
            cin, reduced iron), sugar
            """))
        #expect(food.ingredients == ["Enriched flour (wheat flour, niacin, reduced iron), sugar"])
    }

    /// The common US cereal / snack additives are now known, so a typical
    /// label doesn't fill the result with "Unrecognized" rows.
    @Test func typicalUSLabelHasNoUnrecognizedItems() {
        let ocr = OCRResult(plainText: """
            INGREDIENTS: ENRICHED FLOUR (WHEAT FLOUR, NIACIN, REDUCED IRON,
            THIAMINE MONONITRATE, RIBOFLAVIN, FOLIC ACID), SUGAR, SOYBEAN OIL,
            COCOA PROCESSED WITH ALKALI, HIGH FRUCTOSE CORN SYRUP, LEAVENING
            (BAKING SODA, CALCIUM PHOSPHATE), SALT, SOY LECITHIN, CHOCOLATE,
            ARTIFICIAL FLAVOR, RED 40, YELLOW 5, TBHQ.
            CONTAINS: WHEAT, SOY.
            """, confidence: 0.5)
        let food = parser.parse(ocr)
        let assessment = engine.evaluate(food, for: [peanutAllergy], ocr: ocr)
        let unrecognized = assessment.items.filter { !$0.isRecognized }.map(\.text)
        #expect(unrecognized.isEmpty, "Unrecognized: \(unrecognized)")
        #expect(!noticeIDs(assessment).contains("lowLegibility"))
    }

    /// A Greek yogurt label as an iPhone actually read it, OCR slips included
    /// ("LVE", "PARACASEL").
    @Test func greekYogurtCulturesAreRecognized() throws {
        let ocr = OCRResult(plainText: """
            INGREDIENTS: ORGANIC PASTEURIZED GRADE A NONFAT MILK,
            LVE AND ACTIVE CULTURES (S. THERMOPHILUS, L. BULGARICUS,
            L. ACIDOPHILUS, BIFIDOBACTERIA, L PARACASEL).
            """, confidence: 0.5)
        let food = parser.parse(ocr)
        let milkAllergy = PersonProfile(id: "sam", name: "Sam",
                                        allergies: [AllergyEntry(conceptID: "milk", severity: .avoid)])
        let assessment = engine.evaluate(food, for: [peanutAllergy, milkAllergy], ocr: ocr)
        let unrecognized = assessment.items.filter { !$0.isRecognized }.map(\.text)
        #expect(unrecognized.isEmpty, "Unrecognized: \(unrecognized)")

        let maya = try #require(assessment.verdicts.first { $0.person.id == "maya" })
        let sam = try #require(assessment.verdicts.first { $0.person.id == "sam" })
        #expect(maya.level == .ok)
        #expect(sam.level == .avoid)
    }

    @Test func oneLetterSlipsOnlyForLongerWords() {
        let graph = TestSupport.graph
        #expect(graph.matchesAllowingOCRSlips(in: "PARACASEL").isEmpty)  // no alias "paracasei" alone
        #expect(graph.matchesAllowingOCRSlips(in: "L PARACASEL").first?.conceptID == "cultures")
        #expect(graph.matchesAllowingOCRSlips(in: "quinzonite").isEmpty)
        // Short words must match exactly: "eat" is not "oat".
        #expect(graph.matchesAllowingOCRSlips(in: "eat").isEmpty)
    }

    @Test func ingredientIsNeverUsedAsTheProductName() {
        let ingredients = ["ORGANIC PASTEURIZED GRADE A NONFAT MILK", "LIVE AND ACTIVE CULTURES"]
        #expect(ScanPipeline.productName("ORGANIC PASTEURIZED GRADE A NONFAT MILK",
                                         ingredients: ingredients, fallback: "Greek Yogurt") == "Greek Yogurt")
        #expect(ScanPipeline.productName("Kirkland Greek Yogurt", ingredients: ingredients,
                                         fallback: "x") == "Kirkland Greek Yogurt")
    }

    /// A one-ingredient product is rightly named after its ingredient, and
    /// "Product of India" is never a name.
    @Test func singleIngredientProductKeepsItsName() {
        #expect(ScanPipeline.productName("Ghee", ingredients: ["Ghee"], fallback: "PRODUCT OF INDIA") == "Ghee")
        #expect(ScanPipeline.productName("PRODUCT OF INDIA", ingredients: ["ghee"],
                                         fallback: "PRODUCT OF INDIA") == "Scanned label")
    }

    @Test func originLineIsNotTheProductNameWithoutAI() {
        let food = parser.parse(OCRResult(plainText: """
            PRODUCT OF INDIA
            INGREDIENTS: GHEE (CLARIFIED BUTTER)
            """))
        #expect(food.name != "PRODUCT OF INDIA")
        #expect(FallbackParser.isBoilerplate("Product of India"))
        #expect(!FallbackParser.isBoilerplate("Pure Desi Ghee"))
    }

    @Test func singleIngredientNamesTheProductWithoutAI() {
        let food = parser.parse(OCRResult(plainText: "PRODUCT OF INDIA\nINGREDIENTS: GHEE"))
        #expect(food.name == "GHEE")
    }

    // MARK: Package fronts

    @Test func packageFrontAsksForTheIngredientList() throws {
        let ocr = OCRResult(plainText: """
            REESE'S
            Milk Chocolate Peanut Butter Cups
            FAMILY SIZE
            NET WT 10.5 OZ (297g)
            """, confidence: 0.5)
        let food = parser.parse(ocr)
        let assessment = engine.evaluate(food, for: [peanutAllergy], ocr: ocr)
        let ids = noticeIDs(assessment)

        #expect(food.source == .packageFront)
        #expect(ids.contains("packageFront"))
        #expect(!ids.contains("lowLegibility"))
        // The peanut in the product name is still caught.
        let maya = try #require(assessment.verdicts.first)
        #expect(maya.level == .avoid)
        // Slogans and pack sizes aren't reported as unknown ingredients.
        #expect(!maya.findings.contains { $0.kind == .unrecognized })
    }

    @Test func packageFrontWithNoKnownWordsIsUnverified() throws {
        let ocr = OCRResult(plainText: "SUPER CRUNCH\nThe original since 1952\nFamily size", confidence: 1)
        let food = parser.parse(ocr)
        let assessment = engine.evaluate(food, for: [peanutAllergy], ocr: ocr)
        let maya = try #require(assessment.verdicts.first)
        #expect(food.source == .packageFront)
        #expect(maya.level == .unverified)
    }

    /// Ingredients the model guesses for a package front aren't printed on
    /// it, so they can't be checked and are dropped.
    @Test func modelGuessesOnAPackageFrontAreDropped() {
        let ocr = OCRResult(plainText: "Chocolate Bar\nSmooth & creamy")
        let food = ParsedFood(name: "Chocolate Bar", source: .packageFront,
                              ingredients: ["sugar", "peanuts", "cocoa butter"], reader: .model)
        let assessment = engine.evaluate(food, for: [peanutAllergy], ocr: ocr)
        #expect(assessment.items.isEmpty)
        #expect(!assessment.notices.contains { $0.kind == .notOnLabel })
    }
}
