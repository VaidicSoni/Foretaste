import CoreGraphics
import Foundation
import Testing
@testable import Foretaste

/// Nutrition panels: reading the numbers (rules and model), and the
/// condition rules that use them.
@Suite("Nutrition panels")
struct NutritionTests {
    let parser = NutritionParser()
    let engine = SafetyEngine(graph: TestSupport.graph)

    private func amount(_ nutrition: Nutrition, _ nutrient: Nutrient) -> Double? {
        nutrition.amount(of: nutrient)?.amount
    }

    // MARK: Reading panels without AI

    @Test func usPanelPerServing() {
        let nutrition = parser.parse(text: """
            Nutrition Facts
            Serving size 1/2 cup (120mL)
            Calories 90
            % Daily Value*
            Total Fat 0g 0%
            Sodium 890mg 39%
            Total Carbohydrate 20g 7%
            Total Sugars 12g
            Includes 10g Added Sugars 20%
            Protein 2g
            Potassium 310mg 6%
            * The % Daily Value (DV) tells you how much a nutrient in a serving of food contributes to a daily diet. 2,000 calories a day is used for general nutrition advice.
            """)
        #expect(nutrition.basis == .perServing)
        #expect(nutrition.servingSize == "1/2 cup (120mL)")
        #expect(amount(nutrition, .calories) == 90)
        #expect(amount(nutrition, .sodium) == 890)
        #expect(nutrition.amount(of: .sodium)?.percentDailyValue == 39)
        #expect(amount(nutrition, .totalSugars) == 12)
        #expect(amount(nutrition, .addedSugars) == 10)
        #expect(nutrition.amount(of: .addedSugars)?.percentDailyValue == 20)
        #expect(amount(nutrition, .potassium) == 310)
        // Protein has no printed %; it's worked out from the Daily Value.
        #expect(nutrition.amount(of: .protein)?.percentDailyValue == 4)
    }

    /// Vision's table reader gives cells; the result must be the same.
    @Test func tableCellsReadLikeLines() {
        let nutrition = parser.parse(rows: [["Sodium", "890mg", "39%"], ["Total Fat 8g", "10%"]])
        #expect(amount(nutrition, .sodium) == 890)
        #expect(amount(nutrition, .totalFat) == 8)
    }

    @Test func europeanPanelPer100WithSalt() {
        let nutrition = parser.parse(rows: [
            ["Nutrition", "per 100 g", "per portion (30 g)"],
            ["Energy", "1046 kJ / 250 kcal", "314 kJ / 75 kcal"],
            ["Fat", "3,1 g", "0,9 g"],
            ["of which saturates", "1,2 g", "0,4 g"],
            ["Carbohydrate", "60 g", "18 g"],
            ["of which sugars", "24 g", "7,2 g"],
            ["Salt", "1,8 g", "0,54 g"],
        ])
        #expect(nutrition.basis == .per100)
        #expect(amount(nutrition, .calories) == 250)
        #expect(amount(nutrition, .totalFat) == 3.1)
        #expect(amount(nutrition, .saturatedFat) == 1.2)
        #expect(amount(nutrition, .totalSugars) == 24)
        #expect(amount(nutrition, .sodium) == 720)
        #expect(nutrition.amount(of: .sodium)?.isFromSalt == true)
        #expect(nutrition.amount(of: .sodium)?.percentDailyValue == nil)
    }

    @Test func portionColumnFirstStillReadsPer100() {
        let nutrition = parser.parse(rows: [
            ["", "pro Portion (30 g)", "pro 100 g"],
            ["Zucker", "7 g", "23 g"],
            ["Salz", "0,3 g", "1 g"],
        ])
        #expect(amount(nutrition, .totalSugars) == 23)
        #expect(amount(nutrition, .sodium) == 400)
    }

    @Test func frenchAndGermanRowNames() {
        let french = parser.parse(text: "Pour 100 g\nMatières grasses 20 g\ndont acides gras saturés 8 g\nSel 2 g")
        #expect(amount(french, .totalFat) == 20)
        #expect(amount(french, .saturatedFat) == 8)
        #expect(amount(french, .sodium) == 800)
        let german = parser.parse(text: "je 100 g\nFett 5 g\ndavon gesättigte Fettsäuren 2 g\nEiweiß 6 g")
        #expect(amount(german, .saturatedFat) == 2)
        #expect(amount(german, .protein) == 6)
    }

    /// Linear labels put everything on one line.
    @Test func linearLabelIsSplitIntoNutrients() {
        let nutrition = parser.parse(text: "Nutrition Facts Serving size 1 bar, Calories 190, Total Fat 8g (10% DV), Sat. Fat 1g (5% DV), Sodium 95mg (4% DV), Total Sugars 12g")
        #expect(amount(nutrition, .totalFat) == 8)
        #expect(amount(nutrition, .saturatedFat) == 1)
        #expect(amount(nutrition, .sodium) == 95)
        #expect(amount(nutrition, .totalSugars) == 12)
    }

    @Test func notNutrientRowsAreIgnored() {
        let nutrition = parser.parse(text: "Trans Fat 0g\nCholesterol 5mg 2%\nDietary Fiber 3g 11%\n2,000 calories a day is used for general nutrition advice.")
        #expect(nutrition.amounts.isEmpty)
    }

    // MARK: The model's reading is checked

    @Test func modelNumbersMustBePrintedInTheTable() {
        let table = NutritionTable(rows: [["Sodium", "890mg", "39%"], ["Total Sugars", "12g"]], box: nil)
        let generated = GeneratedNutrition(isPer100: false, servingSize: "", rows: [
            GeneratedNutrientRow(nutrient: .sodium, amount: "890 mg", percentDailyValue: "39%"),
            // Not on the panel: dropped.
            GeneratedNutrientRow(nutrient: .potassium, amount: "500mg", percentDailyValue: "11%"),
            // The amount is printed but this % isn't: the % is dropped and worked out.
            GeneratedNutrientRow(nutrient: .totalSugars, amount: "12g", percentDailyValue: "40%"),
        ])
        let nutrition = NutritionReader.nutrition(from: generated, table: table)
        #expect(amount(nutrition, .sodium) == 890)
        #expect(nutrition.amount(of: .potassium) == nil)
        #expect(nutrition.amount(of: .totalSugars)?.percentDailyValue == nil)
        #expect(nutrition.reader == .model)
    }

    @Test func mergeKeepsTheHigherAmountAndFillsGaps() {
        let rules = Nutrition(basis: .perServing, amounts: [
            NutrientAmount(nutrient: .sodium, amount: 80, percentDailyValue: 3)
        ])
        let model = Nutrition(basis: .perServing, amounts: [
            NutrientAmount(nutrient: .sodium, amount: 800, percentDailyValue: 35),
            NutrientAmount(nutrient: .potassium, amount: 310, percentDailyValue: 7),
        ], reader: .model)
        let merged = rules.merged(with: model)
        #expect(amount(merged, .sodium) == 800)
        #expect(amount(merged, .potassium) == 310)

        let otherBasis = Nutrition(basis: .per100, amounts: [NutrientAmount(nutrient: .sodium, amount: 2000)])
        #expect(rules.merged(with: otherBasis) == rules)
    }

    // MARK: Rules

    @Test func everyNutrientRuleCitesASourceAndKnownCondition() {
        let graph = TestSupport.graph
        let conditions = Set(graph.data.conditions.map(\.id))
        #expect(!graph.data.nutrientRules.isEmpty)
        for rule in graph.data.nutrientRules {
            #expect(!rule.source.isEmpty, "\(rule.condition) \(rule.nutrient)")
            #expect(conditions.contains(rule.condition), "\(rule.condition)")
        }
    }

    private func level(_ nutrition: Nutrition?, conditions: [String]) -> (Level, [Finding]) {
        let person = PersonProfile(name: "Rosa", conditions: conditions)
        let food = ParsedFood(name: "Soup", ingredients: ["water, tomato"], nutrition: nutrition)
        let verdict = engine.evaluate(food, for: [person], ocr: OCRResult(plainText: "water, tomato")).verdicts[0]
        return (verdict.level, verdict.findings)
    }

    @Test func highSodiumIsACautionForHighBloodPressure() throws {
        let nutrition = Nutrition(basis: .perServing, amounts: [
            NutrientAmount(nutrient: .sodium, amount: 890, percentDailyValue: 39)
        ])
        let (result, findings) = level(nutrition, conditions: ["hypertension"])
        #expect(result == .caution)
        let finding = try #require(findings.first { $0.kind == .nutrition })
        #expect(finding.reason.contains("890 mg"))
        #expect(finding.source?.contains("FDA") == true)
        // The same soup is no concern for someone without the condition.
        #expect(level(nutrition, conditions: []).0 == .ok)
    }

    @Test func lowAmountsRaiseNothing() {
        let nutrition = Nutrition(basis: .perServing, amounts: [
            NutrientAmount(nutrient: .sodium, amount: 140, percentDailyValue: 6)
        ])
        #expect(level(nutrition, conditions: ["hypertension", "ckd"]).0 == .ok)
    }

    @Test func per100UsesUKLimits() {
        let salty = Nutrition(basis: .per100, amounts: [
            NutrientAmount(nutrient: .sodium, amount: 720, isFromSalt: true)
        ])
        let (result, findings) = level(salty, conditions: ["hypertension"])
        #expect(result == .caution)
        #expect(findings.first?.reason.contains("1.8 g of salt") == true)
    }

    @Test func totalSugarsCountOnlyWithoutAddedSugars() {
        let withAdded = Nutrition(basis: .perServing, amounts: [
            NutrientAmount(nutrient: .totalSugars, amount: 30, percentDailyValue: nil),
            NutrientAmount(nutrient: .addedSugars, amount: 2, percentDailyValue: 4),
        ])
        #expect(level(withAdded, conditions: ["diabetes"]).0 == .ok)
        let europe = Nutrition(basis: .per100, amounts: [NutrientAmount(nutrient: .totalSugars, amount: 40)])
        #expect(level(europe, conditions: ["diabetes"]).0 == .caution)
    }

    @Test func unreadablePanelIsUnverifiedOnlyForThoseWhoNeedIt() {
        #expect(level(.unreadable, conditions: ["hypertension"]).0 == .unverified)
        #expect(level(.unreadable, conditions: []).0 == .ok)
        // No nutrition photo at all: nothing is claimed either way.
        #expect(level(nil, conditions: ["hypertension"]).0 == .ok)
    }

    // MARK: Package front name

    @Test func frontNameIsTheBiggestText() {
        let ocr = OCRResult(lines: [
            OCRLine(text: "Hearth & Field", box: CGRect(x: 0, y: 0, width: 0.5, height: 0.03), words: []),
            OCRLine(text: "TOMATO SOUP", box: CGRect(x: 0, y: 0.1, width: 0.8, height: 0.08), words: []),
            OCRLine(text: "NET WT 10.75 OZ", box: CGRect(x: 0, y: 0.9, width: 0.4, height: 0.09), words: []),
        ], confidence: 1)
        #expect(FrontNameFinder.name(in: ocr) == "TOMATO SOUP")
    }
}

/// The bundled two-photo sample, through real rendering, Vision and the rules.
@Suite("Scan in steps", .serialized)
@MainActor
struct ScanInStepsTests {
    @Test func tomatoSoupNutritionIsReadFromThePanelPhoto() async throws {
        let pipeline = ScanPipeline(graph: TestSupport.graph, dishes: DishCatalog.loadBundled(from: Bundle(for: Person.self)))
        let photos = try #require(DemoSample.tomatoSoup.renderPhotos())
        #expect(photos.nutrition != nil)
        let rosa = PersonProfile(id: "rosa", name: "Rosa", conditions: ["hypertension"])
        let dad = PersonProfile(id: "dad", name: "Dad", medications: ["warfarin"])
        let result = await pipeline.scan(photos, people: [rosa, dad], useAI: false)

        let nutrition = try #require(result.assessment.food.nutrition)
        #expect(nutrition.amount(of: .sodium)?.amount == 890, "\(nutrition.amounts)")
        #expect(nutrition.amount(of: .addedSugars)?.percentDailyValue == 20, "\(nutrition.amounts)")
        #expect(result.nutritionImage != nil)

        let levels = Dictionary(uniqueKeysWithValues: result.assessment.verdicts.map { ($0.person.id, $0.level) })
        #expect(levels["rosa"] == .caution)
        #expect(levels["dad"] == .ok, "\(result.assessment.verdicts.last?.findings.map(\.title) ?? [])")
    }
}

/// A real Kirkland Greek yogurt photo: the % column slipped a row, so
/// "Includes 0g Added Sugars" was read with protein's 36%.
@Suite("Nutrition sanity checks")
struct NutritionSanityTests {
    @Test func percentThatDoesNotFitItsAmountIsReplaced() {
        let nutrition = Nutrition(basis: .perServing, amounts: [
            NutrientAmount(nutrient: .addedSugars, amount: 0, percentDailyValue: 36),
            NutrientAmount(nutrient: .protein, amount: 18, percentDailyValue: 36),
            NutrientAmount(nutrient: .sodium, amount: 60, percentDailyValue: 3),
        ]).withComputedDailyValues()
        #expect(nutrition.amount(of: .addedSugars)?.percentDailyValue == 0)
        #expect(nutrition.amount(of: .protein)?.percentDailyValue == 36)
        #expect(nutrition.amount(of: .sodium)?.percentDailyValue == 3)

        let diabetic = PersonProfile(name: "Rosa", conditions: ["diabetes"])
        let food = ParsedFood(name: "Greek yogurt", ingredients: ["milk"], nutrition: nutrition)
        let verdict = SafetyEngine(graph: TestSupport.graph)
            .evaluate(food, for: [diabetic], ocr: OCRResult(plainText: "milk")).verdicts[0]
        #expect(verdict.level == .ok)
    }

    @Test func onlyNutrientsToLimitAreEverHigh() {
        #expect(Nutrient.sodium.isOneToLimit)
        #expect(Nutrient.addedSugars.isOneToLimit)
        #expect(!Nutrient.protein.isOneToLimit)
        #expect(!Nutrient.calories.isOneToLimit)
    }
}
