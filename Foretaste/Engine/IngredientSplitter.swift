import Foundation

/// Breaks an ingredient line into individual ingredients.
///
/// "Chocolat 20% (sucre, beurre de cacao), ARACHIDES" →
/// ["Chocolat", "sucre", "beurre de cacao", "ARACHIDES"]. Sub-ingredients in
/// brackets become their own items so each one is checked and an unknown
/// parent word ("Chocolat") is reported on its own.
nonisolated enum IngredientSplitter {
    /// Characters that separate ingredients on labels, including the
    /// full-width and ideographic forms used on Chinese and Japanese labels.
    private static let separators: Set<Character> = [
        ",", ";", ":", "(", ")", "[", "]", "{", "}",
        "，", "；", "：", "（", "）", "【", "】", "「", "」", "、", "•", "·", "\n"
    ]

    static func split(_ text: String) -> [String] {
        // Strip percentages first so a decimal comma ("12,5 %") isn't
        // mistaken for an ingredient separator.
        let withoutPercentages = text.replacing(/\d+(?:[.,]\d+)?\s*[%％]/, with: " ")

        var pieces: [String] = []
        var current = ""
        for character in withoutPercentages {
            if separators.contains(character) {
                pieces.append(current)
                current = ""
            } else {
                current.append(character)
            }
        }
        pieces.append(current)

        let trimSet = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ".。*-–—_/|"))
        return pieces
            .map { $0.trimmingCharacters(in: trimSet) }
            .filter { piece in piece.contains { $0.isLetter } }
    }

    /// Words that only glue a list together ("contains 2% or less of", "and").
    /// A piece made only of these isn't an ingredient. Compared after
    /// normalization, so plurals are already trimmed ("contains" → "contain").
    private static let fillerWords: Set<String> = [
        "contain", "contient", "contiene", "enthalt", "less", "than", "or", "of", "and",
        "the", "following", "more", "one", "each", "added", "le", "la",
        "de", "du", "des", "et", "ou", "moin", "y", "o", "menos", "und", "oder", "weniger",
        "e", "di", "meno", "with", "avec", "con", "mit", "from", "en", "in",
        // Units and pack sizes ("12 FL OZ (355 mL)", "Net Wt 57 g").
        "g", "kg", "mg", "ml", "cl", "l", "oz", "fl", "lb", "net", "wt", "weight", "ℓ", "枚", "個", "克", "毫升"
    ]

    /// True when a piece is only glue words and numbers.
    static func isFiller(_ normalized: String) -> Bool {
        let tokens = normalized.split(separator: " ").map(String.init)
            .filter { !$0.allSatisfy(\.isNumber) }
        return !tokens.isEmpty && tokens.allSatisfy { fillerWords.contains($0) }
    }
}
