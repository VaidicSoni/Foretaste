import Foundation

/// The app's ingredient knowledge, loaded once from `ingredient_graph.json`.
///
/// Builds a normalized alias index so any label word in any supported
/// language resolves to a concept, and resolves parent chains so
/// "lactosérum" → whey → milk reaches a milk allergy.
nonisolated struct IngredientGraph: Sendable {
    enum LoadError: Error {
        case missingResource(String)
    }

    /// One searchable alias, pre-normalized.
    private struct AliasEntry: Sendable {
        var key: String
        var conceptID: String
        var language: String
        /// Matched anywhere, even inside longer words (CJK text, or German
        /// compounds marked with "*" in the JSON, like "*milch" in "Vollmilchpulver").
        var matchesInsideWords: Bool
    }

    let data: IngredientGraphData
    private let conceptsByID: [String: Concept]
    private let aliasIndex: [String: AliasEntry]
    /// Longest first, so "peanut butter" wins over "butter".
    private let aliasesByLength: [AliasEntry]
    private let ancestorsByID: [String: Set<String>]
    private let mayContainKeys: [String]
    private let containsKeys: [String]
    private let headerKeys: [String]

    // MARK: - Loading

    /// Loads the bundled graph. Call once and share the result.
    static func loadBundled(from bundle: Bundle = .main) throws -> IngredientGraph {
        guard let url = bundle.url(forResource: "ingredient_graph", withExtension: "json") else {
            throw LoadError.missingResource("ingredient_graph.json")
        }
        let raw = try Data(contentsOf: url)
        let decoded = try JSONDecoder().decode(IngredientGraphData.self, from: raw)
        return IngredientGraph(data: decoded)
    }

    init(data: IngredientGraphData) {
        self.data = data

        var byID: [String: Concept] = [:]
        for concept in data.concepts {
            byID[concept.id] = concept
        }
        conceptsByID = byID

        // Build the alias index. If two concepts claim the same alias, the
        // first one in the file wins; a unit test makes sure that never happens.
        var index: [String: AliasEntry] = [:]
        for concept in data.concepts {
            for (language, names) in concept.aliases.sorted(by: { $0.key < $1.key }) {
                for name in names {
                    let compound = name.hasPrefix("*")
                    let key = TextNormalizer.normalize(compound ? String(name.dropFirst()) : name)
                    guard !key.isEmpty, index[key] == nil else { continue }
                    index[key] = AliasEntry(
                        key: key,
                        conceptID: concept.id,
                        language: language,
                        matchesInsideWords: compound || TextNormalizer.isSpaceless(key)
                    )
                }
            }
        }
        aliasIndex = index
        aliasesByLength = index.values.sorted {
            $0.key.count != $1.key.count ? $0.key.count > $1.key.count : $0.key < $1.key
        }

        var ancestors: [String: Set<String>] = [:]
        for concept in data.concepts {
            ancestors[concept.id] = Self.collectAncestors(of: concept.id, in: byID)
        }
        ancestorsByID = ancestors

        mayContainKeys = Self.normalizedPhrases(data.mayContainPhrases)
        containsKeys = Self.normalizedPhrases(data.containsPhrases)
        headerKeys = Self.normalizedPhrases(data.ingredientHeaders)
    }

    // MARK: - Lookup

    func concept(_ id: String) -> Concept? {
        conceptsByID[id]
    }

    var allConcepts: [Concept] { data.concepts }

    /// Exact lookup of a whole ingredient name in any language.
    func lookup(_ name: String) -> Concept? {
        aliasIndex[TextNormalizer.normalize(name)].flatMap { conceptsByID[$0.conceptID] }
    }

    /// The concept itself plus every parent, grandparent… ("whey" → whey, milk).
    func ancestors(of conceptID: String) -> Set<String> {
        ancestorsByID[conceptID] ?? [conceptID]
    }

    /// Finds every known concept mentioned in a piece of text, in reading order.
    ///
    /// Longest aliases are tried first and a matched span can't be reused, so
    /// "beurre de cacahuète" reads as peanut, not butter + peanut.
    func matches(in text: String) -> [ConceptMatch] {
        let normalized = TextNormalizer.normalize(text)
        guard !normalized.isEmpty else { return [] }
        let characters = Array(normalized)
        var claimed = [Bool](repeating: false, count: characters.count)
        var found: [ConceptMatch] = []

        for entry in aliasesByLength where entry.key.count <= characters.count {
            for range in normalized.ranges(of: entry.key) {
                let start = normalized.distance(from: normalized.startIndex, to: range.lowerBound)
                let end = start + entry.key.count
                if !entry.matchesInsideWords {
                    // Whole words only: "egg" must not match inside "eggplant".
                    let startsWord = start == 0 || characters[start - 1] == " "
                    let endsWord = end == characters.count || characters[end] == " "
                    guard startsWord, endsWord else { continue }
                }
                guard !claimed[start..<end].contains(true) else { continue }
                for position in start..<end { claimed[position] = true }
                found.append(ConceptMatch(
                    conceptID: entry.conceptID,
                    alias: entry.key,
                    language: entry.language,
                    offset: start
                ))
            }
        }
        return found.sorted { $0.offset < $1.offset }
    }

    /// `matches(in:)`, falling back to a near-miss when nothing matches exactly.
    ///
    /// Camera OCR often drops or swaps one letter ("LVE AND ACTIVE CULTURES",
    /// "L PARACASEL"). When a whole ingredient is one or two letters away from
    /// a known alias, it's almost certainly that ingredient, and calling it
    /// "Unrecognized" only hides what's really there.
    func matchesAllowingOCRSlips(in text: String) -> [ConceptMatch] {
        let exact = matches(in: text)
        guard exact.isEmpty else { return exact }
        return closeMatch(for: text).map { [$0] } ?? []
    }

    /// The alias closest to the whole of `text`, if it's within a small edit
    /// distance. Short words need an exact match: "oat" vs "eat" is not a slip.
    private func closeMatch(for text: String) -> ConceptMatch? {
        let normalized = TextNormalizer.normalize(text)
        // Spaceless scripts are matched as substrings already; a one-character
        // change there is a different word, not a slip.
        guard normalized.count >= 6, !TextNormalizer.isSpaceless(normalized) else { return nil }
        let allowed = normalized.count >= 12 ? 2 : 1

        var best: (entry: AliasEntry, distance: Int)?
        for entry in aliasesByLength where !entry.matchesInsideWords
            && abs(entry.key.count - normalized.count) <= allowed
            && entry.key.count >= 6 {
            let distance = LabelCrossCheck.editDistance(normalized, entry.key)
            if distance <= allowed, distance < (best?.distance ?? .max) {
                best = (entry, distance)
            }
        }
        return best.map {
            ConceptMatch(conceptID: $0.entry.conceptID, alias: $0.entry.key, language: $0.entry.language, offset: 0)
        }
    }

    // MARK: - Label phrases

    /// Normalized "may contain" phrases in every language, longest first.
    var mayContainPhrases: [String] { mayContainKeys }
    /// Normalized "contains" phrases in every language, longest first.
    var containsPhrases: [String] { containsKeys }
    /// Normalized ingredient-list headers ("ingredients", "zutaten"…), longest first.
    var ingredientHeaders: [String] { headerKeys }

    // MARK: - Catalogs

    func condition(_ id: String) -> CatalogItem? { data.conditions.first { $0.id == id } }
    func medication(_ id: String) -> CatalogItem? { data.medications.first { $0.id == id } }
    func diet(_ id: String) -> CatalogItem? { data.diets.first { $0.id == id } }

    /// Concepts a person can list as an allergy: allergens and their groups,
    /// plus foods people commonly react to.
    var allergyChoices: [Concept] {
        data.concepts
            .filter { $0.kind == .allergen || $0.id == "coconut" || $0.id == "gluten" }
            .sorted { $0.name < $1.name }
    }

    // MARK: - Private

    private static func collectAncestors(of id: String, in concepts: [String: Concept]) -> Set<String> {
        var result: Set<String> = [id]
        var queue = [id]
        // Breadth-first walk; `result` doubles as the visited set, so a cycle
        // in the JSON can't loop forever.
        while let current = queue.popLast() {
            for parent in concepts[current]?.parents ?? [] where !result.contains(parent) {
                result.insert(parent)
                queue.append(parent)
            }
        }
        return result
    }

    private static func normalizedPhrases(_ phrases: [String: [String]]) -> [String] {
        let all = phrases.values.flatMap { $0 }.map(TextNormalizer.normalize).filter { !$0.isEmpty }
        return Array(Set(all)).sorted { $0.count > $1.count }
    }
}
