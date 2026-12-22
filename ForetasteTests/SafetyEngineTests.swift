import CoreGraphics
import Foundation
import Testing
@testable import Foretaste

@Suite("Safety engine")
struct SafetyEngineTests {
    let engine = SafetyEngine(graph: TestSupport.graph)

    // The demo household, plus a few extra profiles for edge cases.
    let maya = PersonProfile(id: "maya", name: "Maya", lifeStage: .child,
                             allergies: [AllergyEntry(conceptID: "peanut", severity: .severe)])
    let dad = PersonProfile(id: "dad", name: "Dad", medications: ["warfarin"])
    let mildPeanut = PersonProfile(id: "mild", name: "Sam",
                                   allergies: [AllergyEntry(conceptID: "peanut", severity: .avoid)])
    let noNeeds = PersonProfile(id: "none", name: "Alex")

    private func evaluate(
        _ food: ParsedFood,
        for people: [PersonProfile],
        ocr: OCRResult? = nil
    ) -> SafetyAssessment {
        // By default the OCR text is exactly what was parsed (rule-based path).
        let text = (food.ingredients + food.containsStatement + food.mayContainStatement).joined(separator: "\n")
        return engine.evaluate(food, for: people, ocr: ocr ?? OCRResult(plainText: text))
    }

    private func verdict(_ assessment: SafetyAssessment, _ person: PersonProfile) throws -> PersonVerdict {
        try #require(assessment.verdicts.first { $0.person.id == person.id })
    }

    // MARK: - Demo script scenarios

    @Test func frenchPeanutCookie() throws {
        let cookie = ParsedFood(
            name: "Biscuits sablés",
            ingredients: ["Farine de blé, sucre, beurre, ARACHIDES (12%), œufs, sel"],
            mayContainStatement: ["Peut contenir des traces de fruits à coque"],
            detectedLanguage: "fr"
        )
        let result = evaluate(cookie, for: [maya, dad])

        let mayaVerdict = try verdict(result, maya)
        #expect(mayaVerdict.level == .avoid)
        let peanut = try #require(mayaVerdict.findings.first { $0.id == "allergy:peanut" })
        #expect(peanut.printedTerms == ["ARACHIDES"])
        #expect(peanut.language == "fr")
        #expect(peanut.reason.contains("listed as “ARACHIDES”"))

        let dadVerdict = try verdict(result, dad)
        #expect(dadVerdict.level == .ok)
        #expect(dadVerdict.findings.isEmpty)
        #expect(dadVerdict.headline == "No listed concerns found")
    }

    @Test func kaleChipsForWarfarin() throws {
        let chips = ParsedFood(name: "Kale chips", ingredients: ["Kale, sunflower oil, sea salt"])
        let result = evaluate(chips, for: [maya, dad])

        let dadVerdict = try verdict(result, dad)
        #expect(dadVerdict.level == .caution)
        let finding = try #require(dadVerdict.findings.first)
        #expect(finding.kind == .medication)
        #expect(finding.reason.contains("vitamin K"))
        #expect(finding.source?.isEmpty == false)

        #expect(try verdict(result, maya).level == .ok)
    }

    @Test func unlabeledBakeryCookieIsUnverified() throws {
        let cookie = ParsedFood(
            name: "Bakery cookie",
            source: .unlabeledFood,
            ingredients: ["wheat flour", "butter", "egg", "sugar"],
            legibility: 1,
            reader: .model
        )
        let result = engine.evaluate(cookie, for: [maya, dad, noNeeds], ocr: .empty)
        for person in [maya, dad, noNeeds] {
            #expect(try verdict(result, person).level == .unverified)
        }
        #expect(result.notices.contains { $0.kind == .noLabel })
    }

    @Test func likelyAllergenInUnlabeledFood() throws {
        let cookie = ParsedFood(name: "Cookie", source: .unlabeledFood,
                                ingredients: ["wheat flour", "peanuts"], reader: .model)
        let result = engine.evaluate(cookie, for: [maya, mildPeanut], ocr: .empty)
        #expect(try verdict(result, maya).level == .avoid)
        #expect(try verdict(result, mildPeanut).level == .caution)
        let finding = try #require(try verdict(result, maya).findings.first { $0.kind == .allergy })
        #expect(finding.reason.hasPrefix("Likely contains"))
    }

    // MARK: - Rule 5: severity wins

    @Test func mayContainWithSevereVersusMildAllergy() throws {
        let bar = ParsedFood(name: "Bar", ingredients: ["Sugar, cocoa butter"],
                             mayContainStatement: ["May contain peanuts"])
        let result = evaluate(bar, for: [maya, mildPeanut])
        #expect(try verdict(result, maya).level == .avoid)
        #expect(try verdict(result, mildPeanut).level == .caution)
    }

    @Test func mayContainAtTheEndOfAnIngredientList() throws {
        let bar = ParsedFood(name: "Bar", ingredients: ["Sugar, cocoa butter. May contain traces of peanuts."])
        let result = evaluate(bar, for: [maya, mildPeanut])
        #expect(try verdict(result, maya).level == .avoid)
        #expect(try verdict(result, mildPeanut).level == .caution, "Treated as may-contain, not an ingredient")
    }

    @Test func repeatedStatementsAppearOnce() throws {
        // The model sometimes copies ingredients into "Contains", and labels
        // repeat "may contain" lines; each ingredient should be listed once.
        let cookie = ParsedFood(
            name: "Biscuits",
            ingredients: ["Farine de blé, ARACHIDES, sel"],
            containsStatement: ["ARACHIDES, sel"],
            mayContainStatement: ["Kann Spuren von Erdnüssen enthalten", "Spuren von Erdnüssen"]
        )
        let result = evaluate(cookie, for: [maya])
        let texts = result.items.map(\.text)
        #expect(texts.filter { $0 == "ARACHIDES" }.count == 1)
        #expect(texts.filter { $0 == "sel" }.count == 1)
        // Peanut is already an ingredient, so the weaker "may contain" repeats go too.
        #expect(!result.items.contains { $0.statement == .mayContain })
        #expect(try verdict(result, maya).level == .avoid)
    }

    @Test func statementPhraseIsStrippedFromItemText() {
        let cookie = ParsedFood(
            name: "Biscuits",
            ingredients: ["Farine de blé, sucre"],
            mayContainStatement: ["Peut contenir des traces de fruits à coque"]
        )
        let item = evaluate(cookie, for: [maya]).items.first { $0.statement == .mayContain }
        #expect(item?.text == "fruits à coque")

        let chocolate = ParsedFood(
            name: "Schokolade",
            ingredients: ["Zucker, Kakaobutter"],
            mayContainStatement: ["Kann Spuren von Erdnüssen enthalten"]
        )
        let german = evaluate(chocolate, for: [maya]).items.first { $0.statement == .mayContain }
        #expect(german?.text == "Erdnüssen")
    }

    @Test func preferNotIsOnlyACaution() throws {
        let person = PersonProfile(name: "Kim", allergies: [AllergyEntry(conceptID: "milk", severity: .prefer)])
        let result = evaluate(ParsedFood(name: "Cake", ingredients: ["sugar, butter"]), for: [person])
        #expect(try verdict(result, person).level == .caution)
    }

    // MARK: - Rule 6: unknown words are surfaced

    @Test func unknownIngredientIsUnverified() throws {
        let food = ParsedFood(name: "Mystery", ingredients: ["Sugar, quinzonite, salt"])
        let result = evaluate(food, for: [maya, noNeeds])

        let mayaVerdict = try verdict(result, maya)
        #expect(mayaVerdict.level == .unverified)
        #expect(mayaVerdict.findings.contains { $0.kind == .unrecognized && $0.printedTerms == ["quinzonite"] })
        // Someone with nothing to avoid isn't affected by an unknown word.
        #expect(try verdict(result, noNeeds).level == .ok)
        #expect(result.unrecognizedItems.map(\.text) == ["quinzonite"])
    }

    @Test func labelBoilerplateIsNotAnIngredient() throws {
        let food = ParsedFood(name: "Soup", ingredients: [
            "Ingredients: water, tomatoes, contains 2% or less of: salt, sugar. For allergens, see ingredients in bold."
        ])
        let result = evaluate(food, for: [maya])
        #expect(result.unrecognizedItems.isEmpty, "\(result.unrecognizedItems.map(\.text))")
        #expect(try verdict(result, maya).level == .ok)
    }

    // MARK: - Rule 3: low confidence escalates

    @Test func lowLegibilityRaisesEveryoneToUnverified() throws {
        let food = ParsedFood(name: "Blurry", ingredients: ["Sugar, salt"], legibility: 0.5)
        let result = evaluate(food, for: [maya, dad, noNeeds])
        for person in [maya, dad, noNeeds] {
            #expect(try verdict(result, person).level == .unverified)
        }
    }

    @Test func lowLegibilityNeverLowersAnAvoid() throws {
        let food = ParsedFood(name: "Blurry", ingredients: ["Sugar, peanuts"], legibility: 0.4)
        #expect(try verdict(evaluate(food, for: [maya]), maya).level == .avoid)
    }

    @Test func emptyLabelIsUnverified() throws {
        let food = ParsedFood(name: "Nothing", ingredients: [])
        #expect(try verdict(evaluate(food, for: [noNeeds]), noNeeds).level == .unverified)
    }

    // MARK: - Rule 4: cross-check the model against OCR

    @Test func hallucinatedIngredientIsFlagged() throws {
        let food = ParsedFood(name: "Crackers", ingredients: ["wheat flour", "sugar", "sesame seeds"], reader: .model)
        let ocr = OCRResult(plainText: "INGREDIENTS: WHEAT FLOUR, SUGAR.")
        let result = engine.evaluate(food, for: [noNeeds], ocr: ocr)

        let notice = try #require(result.notices.first { $0.kind == .notOnLabel })
        #expect(notice.title.contains("sesame seeds"))
        #expect(try verdict(result, noNeeds).level == .unverified)
    }

    @Test func hallucinatedAllergenStillCounts() throws {
        // Escalate, never downgrade: an unconfirmed peanut is still an avoid.
        let food = ParsedFood(name: "Crackers", ingredients: ["wheat flour", "peanuts"], reader: .model)
        let result = engine.evaluate(food, for: [maya], ocr: OCRResult(plainText: "wheat flour"))
        #expect(try verdict(result, maya).level == .avoid)
    }

    @Test func smallOCRTyposStillConfirm() {
        let food = ParsedFood(name: "Cookie", ingredients: ["arachides", "farine de blé"], reader: .model)
        let result = engine.evaluate(food, for: [noNeeds], ocr: OCRResult(plainText: "arachldes, farlne de ble"))
        #expect(result.notices.isEmpty)
    }

    @Test func ruleBasedReadingIsNotCrossChecked() {
        let food = ParsedFood(name: "Cookie", ingredients: ["sugar"], reader: .rules)
        let result = engine.evaluate(food, for: [noNeeds], ocr: OCRResult(plainText: "something else"))
        #expect(!result.notices.contains { $0.kind == .notOnLabel })
    }

    // MARK: - Graph knowledge

    @Test func derivativeTriggersParentAllergy() throws {
        let person = PersonProfile(name: "Lea", allergies: [AllergyEntry(conceptID: "milk", severity: .avoid)])
        let result = evaluate(ParsedFood(name: "Bread", ingredients: ["farine, lactosérum"]), for: [person])
        let finding = try #require(try verdict(result, person).findings.first { $0.kind == .allergy })
        #expect(finding.level == .avoid)
        #expect(finding.reason.contains("whey (milk)"))
    }

    @Test func treeNutAllergyCatchesSpecificNuts() throws {
        let person = PersonProfile(name: "Tom", allergies: [AllergyEntry(conceptID: "tree_nut", severity: .severe)])
        let result = evaluate(ParsedFood(name: "Spread", ingredients: ["Zucker, Haselnüsse, Kakao"]), for: [person])
        #expect(try verdict(result, person).level == .avoid)
    }

    @Test func celiacRules() throws {
        let person = PersonProfile(name: "Ana", conditions: ["celiac"])
        let bread = evaluate(ParsedFood(name: "Bread", ingredients: ["wheat flour, water, yeast, salt"]), for: [person])
        #expect(try verdict(bread, person).level == .avoid)

        let oats = evaluate(ParsedFood(name: "Oats", ingredients: ["Gluten-free oats"]), for: [person])
        #expect(try verdict(oats, person).level == .caution)

        let traces = evaluate(ParsedFood(name: "Rice cake", ingredients: ["rice, salt"],
                                         mayContainStatement: ["May contain wheat"]), for: [person])
        #expect(try verdict(traces, person).level == .caution)
    }

    @Test func pkuAndAspartameENumber() throws {
        let person = PersonProfile(name: "Ben", conditions: ["pku"])
        let result = evaluate(ParsedFood(name: "Soda", ingredients: ["water, E 951, citric acid"]), for: [person])
        #expect(try verdict(result, person).level == .avoid)
    }

    @Test func grapefruitAndStatins() throws {
        let person = PersonProfile(name: "Rosa", lifeStage: .olderAdult, medications: ["statin_cyp3a4"])
        let result = evaluate(ParsedFood(name: "Juice", ingredients: ["pamplemousse, eau"]), for: [person])
        #expect(try verdict(result, person).level == .caution)
    }

    @Test func honeyForInfants() throws {
        let baby = PersonProfile(name: "Leo", lifeStage: .infant)
        let result = evaluate(ParsedFood(name: "Teething biscuit", ingredients: ["oat flour, honey"]), for: [baby, noNeeds])
        #expect(try verdict(result, baby).level == .avoid)
        #expect(try verdict(result, noNeeds).level == .ok)
    }

    @Test func dietRules() throws {
        let vegan = PersonProfile(name: "Vi", diets: ["vegan"])
        let halal = PersonProfile(name: "Omar", diets: ["halal"])
        let gummies = evaluate(ParsedFood(name: "Gummies", ingredients: ["sugar, gelatine, honey"]), for: [vegan, halal])
        #expect(try verdict(gummies, vegan).level == .avoid)
        #expect(try verdict(gummies, halal).level == .caution)
    }

    @Test func japaneseLabel() throws {
        let food = ParsedFood(name: "クッキー", ingredients: ["小麦粉、砂糖、落花生、食塩"], detectedLanguage: "ja")
        let finding = try #require(try verdict(evaluate(food, for: [maya]), maya).findings.first)
        #expect(finding.level == .avoid)
        #expect(finding.printedTerms == ["落花生"])
    }

    // MARK: - Highlights

    @Test func findingsCarryWordBoxes() throws {
        let wordBox = CGRect(x: 0.4, y: 0.2, width: 0.2, height: 0.05)
        let ocr = OCRResult(lines: [
            OCRLine(text: "sucre, ARACHIDES", box: CGRect(x: 0.1, y: 0.2, width: 0.6, height: 0.05), words: [
                OCRWord(text: "sucre,", box: CGRect(x: 0.1, y: 0.2, width: 0.2, height: 0.05)),
                OCRWord(text: "ARACHIDES", box: wordBox)
            ])
        ], confidence: 0.95)
        let food = ParsedFood(name: "Cookie", ingredients: ["sucre, ARACHIDES"])
        let finding = try #require(try verdict(engine.evaluate(food, for: [maya], ocr: ocr), maya).findings.first)
        #expect(finding.boxes == [wordBox])
    }

    @Test func multiWordHighlightUnionsBoxes() throws {
        let ocr = OCRResult(lines: [
            OCRLine(text: "beurre de cacahuète", box: .zero, words: [
                OCRWord(text: "beurre", box: CGRect(x: 0, y: 0, width: 0.1, height: 0.1)),
                OCRWord(text: "de", box: CGRect(x: 0.1, y: 0, width: 0.1, height: 0.1)),
                OCRWord(text: "cacahuète", box: CGRect(x: 0.2, y: 0, width: 0.1, height: 0.1))
            ])
        ], confidence: 1)
        let boxes = HighlightLocator(ocr: ocr).boxes(for: "beurre de cacahuète")
        let box = try #require(boxes.first)
        #expect(boxes.count == 1)
        // Compare with a tolerance: 0.2 + 0.1 isn't exactly 0.3 in floating point.
        #expect(abs(box.minX - 0) < 0.0001 && abs(box.width - 0.3) < 0.0001 && abs(box.height - 0.1) < 0.0001)
    }

    // MARK: - Rule 2: never "safe"

    @Test func neverSaysSafe() {
        for level in Level.allCases {
            #expect(!level.title.localizedCaseInsensitiveContains("safe"))
        }
        let result = evaluate(ParsedFood(name: "Water", ingredients: ["water"]), for: [noNeeds])
        #expect(result.verdicts.allSatisfy { !$0.headline.localizedCaseInsensitiveContains("safe") })
    }

    @Test func printedTermRecovery() {
        #expect(SafetyEngine.printedTerm(for: "arachide", in: "ARACHIDES 12%") == "ARACHIDES")
        #expect(SafetyEngine.printedTerm(for: "beurre de cacahuete", in: "Beurre de cacahuète") == "Beurre de cacahuète")
        #expect(SafetyEngine.printedTerm(for: "milch", in: "Vollmilchpulver") == "Vollmilchpulver")
    }
}
