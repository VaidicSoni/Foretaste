import Foundation
import Testing
@testable import Foretaste

@Suite("Ingredient graph")
struct IngredientGraphTests {
    let graph = TestSupport.graph

    // MARK: - Integrity of the bundled data

    @Test func loadsBundledGraph() {
        #expect(graph.allConcepts.count >= 60)
        #expect(graph.concept("peanut") != nil)
    }

    @Test func everyAliasResolvesToItsOwnConcept() {
        // If two concepts claim the same alias, one of them silently loses it.
        var conflicts: [String] = []
        for concept in graph.allConcepts {
            for name in concept.aliases.values.flatMap({ $0 }) {
                let plain = name.hasPrefix("*") ? String(name.dropFirst()) : name
                let owner = graph.lookup(plain)?.id
                if owner != concept.id {
                    conflicts.append("\(plain): \(concept.id) vs \(owner ?? "nil")")
                }
            }
        }
        #expect(conflicts.isEmpty, "Alias conflicts: \(conflicts)")
    }

    @Test func everyRuleCitesASource() {
        for concept in graph.allConcepts {
            for rule in concept.interactions { #expect(!rule.source.isEmpty, "\(concept.id)") }
            for rule in concept.conditions { #expect(!rule.source.isEmpty, "\(concept.id)") }
            for rule in concept.lifeStages { #expect(!rule.source.isEmpty, "\(concept.id)") }
        }
    }

    @Test func everyReferencedIDExists() {
        let conceptIDs = Set(graph.allConcepts.map(\.id))
        let medicationIDs = Set(graph.data.medications.map(\.id))
        let conditionIDs = Set(graph.data.conditions.map(\.id))

        for concept in graph.allConcepts {
            for parent in concept.parents { #expect(conceptIDs.contains(parent), "\(concept.id) → \(parent)") }
            for rule in concept.interactions { #expect(medicationIDs.contains(rule.medication), "\(rule.medication)") }
            for rule in concept.conditions { #expect(conditionIDs.contains(rule.condition), "\(rule.condition)") }
        }
        for diet in graph.data.diets {
            for id in diet.excludes + diet.cautions { #expect(conceptIDs.contains(id), "\(diet.id) → \(id)") }
        }
    }

    // MARK: - Lookup across languages

    @Test(arguments: [
        "peanut", "PEANUTS", "groundnut", "arachide", "Arachides", "cacahuète",
        "maní", "cacahuete", "Erdnüsse", "arachidi", "落花生", "ピーナッツ", "花生"
    ])
    func peanutAliasesInEveryLanguage(_ name: String) {
        #expect(graph.lookup(name)?.id == "peanut")
    }

    @Test func diacriticsAndLigaturesFold() {
        #expect(graph.lookup("OEUFS")?.id == "egg")
        #expect(graph.lookup("œufs")?.id == "egg")
        #expect(graph.lookup("LACTOSERUM")?.id == "whey")
    }

    @Test func eNumbersMatchHoweverPrinted() {
        #expect(graph.lookup("E951")?.id == "aspartame")
        #expect(graph.lookup("E 951")?.id == "aspartame")
        #expect(graph.lookup("e-951")?.id == "aspartame")
    }

    // MARK: - Parents

    @Test func derivativesReachTheirAllergen() {
        #expect(graph.ancestors(of: "whey").contains("milk"))
        #expect(graph.ancestors(of: "casein").contains("milk"))
        #expect(graph.ancestors(of: "almond").contains("tree_nut"))
        #expect(graph.ancestors(of: "wheat").contains("gluten"))
        #expect(graph.ancestors(of: "soy_sauce").isSuperset(of: ["soy", "wheat", "gluten"]))
    }

    // MARK: - Finding concepts inside label text

    @Test func readsAFrenchIngredientList() {
        let ids = TestSupport.conceptIDs(in: "Farine de BLÉ, sucre, ARACHIDES (12%), lactosérum, sel")
        #expect(ids == ["wheat", "added_sugar", "peanut", "whey", "salt"])
    }

    @Test func longestAliasWins() {
        #expect(TestSupport.conceptIDs(in: "beurre de cacahuète") == ["peanut"])
        #expect(TestSupport.conceptIDs(in: "coconut milk") == ["coconut"])
        #expect(TestSupport.conceptIDs(in: "cocoa butter") == ["cocoa"])
    }

    @Test func wholeWordsOnlyForSpacedLanguages() {
        #expect(TestSupport.conceptIDs(in: "eggplant").isEmpty)
        #expect(!TestSupport.conceptIDs(in: "buckwheat").contains("wheat"))
    }

    @Test func germanCompoundsMatchInsideWords() {
        #expect(TestSupport.conceptIDs(in: "Vollmilchpulver") == ["milk"])
        #expect(TestSupport.conceptIDs(in: "Kokosmilch") == ["coconut"])
        #expect(TestSupport.conceptIDs(in: "Buchweizenmehl") == ["buckwheat"])
        #expect(TestSupport.conceptIDs(in: "Weizenmehl") == ["wheat"])
    }

    @Test func japaneseLabelWithoutSpaces() {
        let ids = TestSupport.conceptIDs(in: "小麦粉、砂糖、乳化剤（大豆由来）")
        #expect(ids == ["wheat", "added_sugar", "emulsifier", "soy"])
        #expect(!ids.contains("milk"), "乳化剤 is an emulsifier, not milk")
    }

    @Test func freeFromClaimsAreNotIngredients() {
        let ids = TestSupport.conceptIDs(in: "Gluten-free oats")
        #expect(!ids.contains("gluten"))
        #expect(ids.contains("oats"))
    }

    @Test func demoHouseholdLoads() throws {
        let household = try DemoHousehold.loadBundled(from: Bundle(for: Person.self))
        #expect(household.people.map(\.name) == ["Maya", "Dad"])
        #expect(household.people[0].allergies == [AllergyEntry(conceptID: "peanut", severity: .severe)])
        #expect(household.people[1].medications == ["warfarin"])
    }
}
