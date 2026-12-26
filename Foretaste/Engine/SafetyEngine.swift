import Foundation

/// Decides what a food means for each person. Pure Swift: no UI, no AI.
///
/// This is the only place a verdict is made. The language model may read the
/// label and explain the result, but it never chooses Avoid / Caution / OK.
/// Every rule here is deterministic and unit tested, so the same label and
/// household always produce the same answer.
nonisolated struct SafetyEngine: Sendable {
    /// Below this, the label is considered hard to read and every verdict is
    /// at least `unverified`.
    static let minimumLegibility = 0.7

    let graph: IngredientGraph

    func evaluate(_ food: ParsedFood, for people: [PersonProfile], ocr: OCRResult) -> SafetyAssessment {
        var food = food
        // "Whole food" is only trusted for exactly one food Foretaste knows.
        // Anything else ("apple, caramel") is mixed food and stays a guess.
        if food.source == .wholeFood && !isSingleKnownFood(food) {
            food.source = .unlabeledFood
        }
        let crossCheck = LabelCrossCheck(ocr: ocr)
        let locator = HighlightLocator(ocr: ocr)
        let items = readItems(of: food, crossCheck: crossCheck)
        let notices = scanNotices(for: food, items: items, crossCheck: crossCheck, locator: locator)
        let verdicts = people.map { person in
            verdict(for: person, items: items, notices: notices, nutrition: food.nutrition, locator: locator)
        }
        return SafetyAssessment(food: food, verdicts: verdicts, items: items, notices: notices)
    }

    // MARK: - Reading the label into items

    private func readItems(of food: ParsedFood, crossCheck: LabelCrossCheck) -> [LabelItem] {
        // Model output must be found in the OCR text; rule-based output came
        // from the OCR text, and unlabeled food has no text to check against.
        let mustConfirm = food.reader == .model && food.source.isPrinted && crossCheck.hasText
        // Words printed on the pack are facts, even on the front: "Peanut
        // Butter Cups" contains peanut. Only unlabeled food and menus are guesses.
        // A whole food is its own only ingredient: an apple is apple.
        let ingredientStatement: LabelItem.Statement =
            food.source.isPrinted || food.source == .wholeFood ? .ingredient : .likely

        var items: [LabelItem] = []
        for line in food.ingredients {
            var lineItems = self.items(in: line, as: ingredientStatement, mustConfirm: mustConfirm, crossCheck: crossCheck)
            if food.source == .packageFront {
                // The front is product names and slogans, not an ingredient
                // list: unknown words there ("Cups", "Family size") aren't
                // ingredients, and model guesses not printed on it can't be
                // checked. Keep only known ingredients that are really printed.
                lineItems = lineItems.filter { $0.isRecognized && $0.confirmedOnLabel }
            }
            items += lineItems
        }
        for line in food.containsStatement {
            items += self.items(in: line, as: .contains, mustConfirm: mustConfirm, crossCheck: crossCheck)
        }
        for line in food.mayContainStatement {
            items += self.items(in: line, as: .mayContain, mustConfirm: mustConfirm, crossCheck: crossCheck)
        }
        return Self.removingRepeats(items)
    }

    private func isSingleKnownFood(_ food: ParsedFood) -> Bool {
        let pieces = food.ingredients.flatMap(IngredientSplitter.split)
        guard pieces.count == 1, let piece = pieces.first else { return false }
        // The whole name must be the known food: "apple" yes, but not
        // "dragon fruit", which only contains the word "fruit".
        let matches = graph.matchesAllowingOCRSlips(in: piece)
        return matches.count == 1 && matches.first?.alias == TextNormalizer.normalize(piece)
    }

    /// Labels (and the model) often say the same thing twice: an allergen in
    /// the list and again in "Contains:", or a "may contain" line read twice.
    /// A later item is dropped when an earlier one at least as certain already
    /// covers the same ingredients, so each appears once in "What we read".
    static func removingRepeats(_ items: [LabelItem]) -> [LabelItem] {
        func certainty(_ statement: LabelItem.Statement) -> Int {
            switch statement {
            case .ingredient, .contains: 2
            case .likely: 1
            case .mayContain: 0
            }
        }
        func key(_ item: LabelItem) -> String {
            item.isRecognized
                ? Set(item.matches.map(\.conceptID)).sorted().joined(separator: "+")
                : TextNormalizer.normalize(item.text)
        }

        var kept: [LabelItem] = []
        for item in items {
            let isRepeat = item.statement != .ingredient && kept.contains { earlier in
                key(earlier) == key(item) && certainty(earlier.statement) >= certainty(item.statement)
            }
            if !isRepeat { kept.append(item) }
        }
        return kept
    }

    private func items(
        in line: String,
        as statement: LabelItem.Statement,
        mustConfirm: Bool,
        crossCheck: LabelCrossCheck
    ) -> [LabelItem] {
        var current = statement
        var result: [LabelItem] = []

        for piece in IngredientSplitter.split(line) {
            let normalized = TextNormalizer.normalize(piece)

            // "…, may contain traces of nuts" at the end of an ingredient list:
            // this piece and everything after it are cross-contact warnings.
            if current == .ingredient || current == .contains,
               graph.mayContainPhrases.contains(where: { normalized.contains($0) }) {
                current = .mayContain
            }

            let matches = graph.matchesAllowingOCRSlips(in: piece)

            // Skip glue that isn't an ingredient: "Ingredients", "Contains",
            // "contains 2% or less of", "For allergens see ingredients in bold".
            if matches.isEmpty && isLabelBoilerplate(normalized) { continue }

            result.append(LabelItem(
                text: current == .ingredient ? piece : strippingStatementPhrase(from: piece),
                statement: current,
                matches: matches,
                confirmedOnLabel: !mustConfirm || crossCheck.contains(piece)
            ))
        }
        return result
    }

    /// "Peut contenir des traces de fruits à coque" → "fruits à coque", so the
    /// item reads as the ingredient, not the whole sentence. The longest
    /// matching phrase is removed, so "may contain traces of" beats "may contain".
    private func strippingStatementPhrase(from piece: String) -> String {
        let normalized = TextNormalizer.normalize(piece)
        let phrases = (graph.mayContainPhrases + graph.containsPhrases).sorted { $0.count > $1.count }
        guard let phrase = phrases.first(where: { normalized.hasPrefix($0 + " ") }),
              !TextNormalizer.isSpaceless(phrase)
        else { return piece }
        var words = Array(piece.split(separator: " ", omittingEmptySubsequences: true))
        let phraseWordCount = phrase.split(separator: " ").count
        guard words.count > phraseWordCount else { return piece }
        words.removeFirst(phraseWordCount)
        // German puts the verb last: "Kann Spuren von Erdnüssen enthalten".
        if words.count > 1, let last = words.last,
           Self.trailingStatementVerbs.contains(TextNormalizer.normalize(String(last))) {
            words.removeLast()
        }
        return words.joined(separator: " ")
    }

    private static let trailingStatementVerbs: Set<String> = ["enthalten", "enthalt"]

    private func isLabelBoilerplate(_ normalized: String) -> Bool {
        if IngredientSplitter.isFiller(normalized) { return true }
        let phrases = graph.ingredientHeaders + graph.containsPhrases + graph.mayContainPhrases
        return phrases.contains { normalized.contains($0) }
    }

    // MARK: - Problems with the scan itself

    /// Findings that apply to everyone, because they're about how much we can
    /// trust what was read. These can only raise a verdict, never lower it.
    private func scanNotices(
        for food: ParsedFood,
        items: [LabelItem],
        crossCheck: LabelCrossCheck,
        locator: HighlightLocator
    ) -> [Finding] {
        var notices: [Finding] = []

        switch food.source {
        case .unlabeledFood:
            notices.append(notice(.noLabel, "noLabel", "No ingredient label",
                                  "This food has no label, so its ingredients are a best guess. Ask before eating."))
        case .wholeFood:
            // Nothing hidden to warn about; the food itself is checked.
            break
        case .menu:
            notices.append(notice(.noLabel, "menu", "Menu description",
                                  "Menus rarely list every ingredient. Ask the staff before ordering."))
        case .packageFront:
            notices.append(notice(.noLabel, "packageFront", "Ingredient list not in the photo",
                                  "This looks like the front of the package. Turn it over and scan the ingredient list for a full check."))
        case .packagedLabel:
            if !items.contains(where: { $0.statement == .ingredient }) {
                notices.append(notice(.noLabel, "noIngredients", "No ingredient list found",
                                      "Foretaste couldn't find an ingredient list. Check the package yourself."))
            }
        }

        if food.legibility < Self.minimumLegibility {
            notices.append(notice(.lowLegibility, "lowLegibility", "Label hard to read",
                                  "Parts of the label couldn't be read clearly, so something may have been missed."))
        }

        if food.reader == .model && food.source.isPrinted && !crossCheck.hasText {
            notices.append(notice(.notOnLabel, "noOCR", "Couldn't double-check the label",
                                  "Text recognition found no words to confirm what Apple Intelligence read."))
        }

        for item in items where !item.confirmedOnLabel {
            var finding = notice(
                .notOnLabel,
                "notOnLabel:\(TextNormalizer.normalize(item.text))",
                "Not found on label: “\(item.text)”",
                "Apple Intelligence read “\(item.text)”, but it isn't in the label text. Check this one yourself."
            )
            finding.printedTerms = [item.text]
            notices.append(finding)
        }
        return notices
    }

    private func notice(_ kind: Finding.Kind, _ id: String, _ title: String, _ reason: String) -> Finding {
        Finding(id: id, kind: kind, level: .unverified, title: title, reason: reason, source: nil,
                conceptID: nil, printedTerms: [], language: nil, boxes: [])
    }

    // MARK: - Per-person verdict

    private func verdict(
        for person: PersonProfile,
        items: [LabelItem],
        notices: [Finding],
        nutrition: Nutrition?,
        locator: HighlightLocator
    ) -> PersonVerdict {
        var findings: [String: Finding] = [:]
        func record(_ finding: Finding) {
            findings[finding.id] = findings[finding.id].map { $0.merged(with: finding) } ?? finding
        }

        for item in items {
            for match in item.matches {
                let printed = Self.printedTerm(for: match.alias, in: item.text)
                let context = MatchContext(
                    item: item,
                    match: match,
                    lineage: graph.ancestors(of: match.conceptID),
                    printed: printed,
                    boxes: locator.boxes(for: printed)
                )
                allergyFindings(for: person, context).forEach(record)
                ruleFindings(for: person, context).forEach(record)
                dietFindings(for: person, context).forEach(record)
            }

            // Unknown words only matter for someone with something to avoid.
            if !item.isRecognized && person.hasDietaryNeeds {
                record(Finding(
                    id: "unrecognized:\(TextNormalizer.normalize(item.text))",
                    kind: .unrecognized,
                    level: .unverified,
                    title: "Unrecognized: “\(item.text)”",
                    reason: "Foretaste doesn't know this ingredient yet. Check it yourself.",
                    source: nil,
                    conceptID: nil,
                    printedTerms: [item.text],
                    language: nil,
                    boxes: locator.boxes(for: item.text)
                ))
            }
        }

        nutritionFindings(for: person, nutrition: nutrition).forEach(record)

        for notice in notices {
            var located = notice
            located.boxes = notice.printedTerms.flatMap { locator.boxes(for: $0) }
            record(located)
        }

        let sorted = findings.values.sorted {
            $0.level != $1.level ? $0.level > $1.level : $0.title < $1.title
        }
        return PersonVerdict(person: person, level: sorted.map(\.level).max() ?? .ok, findings: sorted)
    }

    /// Everything known about one concept match, passed to each rule family.
    private struct MatchContext {
        var item: LabelItem
        var match: ConceptMatch
        /// The matched concept and all its parents.
        var lineage: Set<String>
        var printed: String
        var boxes: [CGRect]

        /// "may contain" and "likely" are possibilities, not facts.
        var isUncertain: Bool { item.statement == .mayContain || item.statement == .likely }
    }

    // MARK: Allergies

    private func allergyFindings(for person: PersonProfile, _ context: MatchContext) -> [Finding] {
        person.allergies.compactMap { allergy in
            guard context.lineage.contains(allergy.conceptID),
                  let allergen = graph.concept(allergy.conceptID),
                  let matched = graph.concept(context.match.conceptID)
            else { return nil }

            let level: Level
            if context.isUncertain {
                // Rule: severity wins. For a severe allergy, cross-contact is
                // a real danger, so "may contain" means avoid.
                level = allergy.severity == .severe ? .avoid : .caution
            } else {
                level = allergy.severity == .prefer ? .caution : .avoid
            }

            let what = matched.id == allergen.id
                ? allergen.name.lowercased()
                : "\(matched.name.lowercased()) (\(allergen.name.lowercased()))"
            let listed = Self.listedAs(context.printed, conceptName: matched.name)

            var reason: String
            switch context.item.statement {
            case .ingredient, .contains:
                reason = "Contains \(what)\(listed)."
            case .mayContain:
                reason = allergy.severity == .severe
                    ? "May contain \(what)\(listed). With a severe allergy, even traces can cause a reaction."
                    : "May contain traces of \(what)\(listed)."
            case .likely:
                reason = "Likely contains \(what). Ask before eating."
            }
            if allergy.severity == .prefer { reason += " Marked as “prefer not”." }

            return Finding(
                id: "allergy:\(allergen.id)",
                kind: .allergy,
                level: level,
                title: allergen.name,
                reason: reason,
                source: allergen.source,
                conceptID: allergen.id,
                printedTerms: [context.printed],
                language: context.match.language,
                boxes: context.boxes
            )
        }
    }

    // MARK: Conditions, medications, life stage

    private func ruleFindings(for person: PersonProfile, _ context: MatchContext) -> [Finding] {
        var results: [Finding] = []
        let isMayContain = context.item.statement == .mayContain

        for conceptID in context.lineage {
            guard let concept = graph.concept(conceptID) else { continue }

            for rule in concept.conditions where person.conditions.contains(rule.condition) {
                // Cross-contact only matters for strict avoidances (gluten in celiac).
                if isMayContain && rule.level < .avoid { continue }
                let name = graph.condition(rule.condition)?.name ?? rule.condition
                results.append(ruleFinding(
                    id: "condition:\(rule.condition):\(concept.id)", kind: .condition,
                    level: rule.level, title: "\(concept.name) · \(name)",
                    reason: rule.reason, source: rule.source, concept: concept, context
                ))
            }

            // Medication and life-stage rules are about eating the food
            // itself, not trace cross-contact.
            guard !isMayContain else { continue }

            for rule in concept.interactions where person.medications.contains(rule.medication) {
                let name = graph.medication(rule.medication)?.name ?? rule.medication
                results.append(ruleFinding(
                    id: "medication:\(rule.medication):\(concept.id)", kind: .medication,
                    level: rule.level, title: "\(concept.name) + \(name)",
                    reason: rule.reason, source: rule.source, concept: concept, context
                ))
            }

            for rule in concept.lifeStages where rule.lifeStage == person.lifeStage {
                results.append(ruleFinding(
                    id: "lifeStage:\(concept.id)", kind: .lifeStage,
                    level: rule.level, title: concept.name,
                    reason: rule.reason, source: rule.source, concept: concept, context
                ))
            }
        }
        return results
    }

    private func ruleFinding(
        id: String, kind: Finding.Kind, level: Level, title: String,
        reason: String, source: String, concept: Concept, _ context: MatchContext
    ) -> Finding {
        Finding(
            id: id,
            kind: kind,
            // A guessed or cross-contact ingredient can't be more than a caution.
            level: context.isUncertain ? min(level, .caution) : level,
            title: title,
            reason: context.item.statement == .likely ? "Likely ingredient. \(reason)" : reason,
            source: source,
            conceptID: concept.id,
            printedTerms: [context.printed],
            language: context.match.language,
            boxes: context.boxes
        )
    }

    // MARK: Nutrition panel

    /// High amounts on a scanned nutrition panel, for people whose condition
    /// makes them matter. Nothing here without a nutrition photo: an
    /// ingredient list says nothing about how much sodium a food has.
    private func nutritionFindings(for person: PersonProfile, nutrition: Nutrition?) -> [Finding] {
        guard let nutrition else { return [] }
        let rules = graph.data.nutrientRules.filter { person.conditions.contains($0.condition) }
        guard !rules.isEmpty else { return [] }

        guard nutrition.isReadable else {
            let names = Set(rules.map(\.nutrient.title.localizedLowercase)).sorted()
            let nutrients = names.formatted(.list(type: .and))
            return [Finding(
                id: "nutrition:unreadable", kind: .nutrition, level: .unverified,
                title: "Nutrition panel hard to read",
                reason: "The nutrition panel couldn't be read, so \(nutrients) \(names.count == 1 ? "wasn't" : "weren't") checked. Check the package yourself.",
                source: nil, conceptID: nil, printedTerms: [], language: nil, boxes: []
            )]
        }

        return rules.compactMap { rule in
            // Total sugars only stand in when added sugars aren't printed
            // (European panels); otherwise milk or fruit sugar would count.
            if rule.nutrient == .totalSugars && nutrition.amount(of: .addedSugars) != nil { return nil }
            guard let reading = nutrition.amount(of: rule.nutrient),
                  NutrientThresholds.isHigh(reading, basis: nutrition.basis)
            else { return nil }
            let condition = graph.condition(rule.condition)?.name ?? rule.condition
            return Finding(
                id: "nutrition:\(rule.condition):\(rule.nutrient.rawValue)",
                kind: .nutrition,
                level: rule.level,
                title: "High \(rule.nutrient.title.localizedLowercase) · \(condition)",
                reason: "\(rule.reason) \(NutrientThresholds.describe(reading, basis: nutrition.basis))",
                source: "\(rule.source); \(NutrientThresholds.source(for: nutrition.basis))",
                conceptID: nil, printedTerms: [], language: nil, boxes: []
            )
        }
    }

    // MARK: Diets

    private func dietFindings(for person: PersonProfile, _ context: MatchContext) -> [Finding] {
        guard context.item.statement != .mayContain else { return [] }
        return person.diets.compactMap { dietID in
            guard let diet = graph.diet(dietID) else { return nil }
            let level: Level
            let hitID: String
            let reason: String
            if let excluded = diet.excludes.first(where: context.lineage.contains) {
                (level, hitID, reason) = (.avoid, excluded, diet.reason ?? "Not part of this diet.")
            } else if let doubtful = diet.cautions.first(where: context.lineage.contains) {
                (level, hitID, reason) = (.caution, doubtful, diet.cautionReason ?? "May not fit this diet.")
            } else {
                return nil
            }
            let conceptName = graph.concept(hitID)?.name ?? hitID
            return Finding(
                id: "diet:\(diet.id):\(hitID)",
                kind: .diet,
                level: context.isUncertain ? min(level, .caution) : level,
                title: "\(conceptName) · \(diet.name)",
                reason: reason,
                source: nil,
                conceptID: hitID,
                printedTerms: [context.printed],
                language: context.match.language,
                boxes: context.boxes
            )
        }
    }

    // MARK: - Printed terms

    /// " (listed as “arachides”)" when the label used a different word than
    /// the concept's English name; empty otherwise.
    private static func listedAs(_ printed: String, conceptName: String) -> String {
        TextNormalizer.normalize(printed) == TextNormalizer.normalize(conceptName)
            ? ""
            : " (listed as “\(printed)”)"
    }

    /// Recovers the original spelling of a matched alias from the label
    /// text, e.g. alias "arachide" in "ARACHIDES 12%" → "ARACHIDES".
    static func printedTerm(for alias: String, in text: String) -> String {
        // Spaceless scripts: slide a window over the characters.
        if TextNormalizer.isSpaceless(alias) {
            let characters = Array(text)
            let length = alias.count
            if characters.count >= length {
                for start in 0...(characters.count - length) {
                    let window = String(characters[start..<start + length])
                    if TextNormalizer.normalize(window) == alias { return window }
                }
            }
            return alias
        }

        // Word runs with their positions in the original text.
        var runs: [Range<String.Index>] = []
        var runStart: String.Index?
        for index in text.indices {
            let isWordCharacter = text[index].isLetter || text[index].isNumber
            if isWordCharacter, runStart == nil { runStart = index }
            if !isWordCharacter, let start = runStart {
                runs.append(start..<index)
                runStart = nil
            }
        }
        if let start = runStart { runs.append(start..<text.endIndex) }

        // A phrase of one or more whole words: "beurre de cacahuète".
        let wordCount = alias.split(separator: " ").count
        for first in runs.indices {
            for last in first..<min(first + wordCount + 2, runs.count) {
                let candidate = String(text[runs[first].lowerBound..<runs[last].upperBound])
                if TextNormalizer.normalize(candidate) == alias { return candidate }
            }
        }

        // Inside a compound word: "Vollmilchpulver" for "milch".
        for run in runs where TextNormalizer.normalize(String(text[run])).contains(alias) {
            return String(text[run])
        }
        return text
    }
}
