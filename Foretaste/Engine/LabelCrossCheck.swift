import Foundation

/// Checks that what the model "read" is really printed on the label.
///
/// The model can hallucinate; Vision OCR can't invent words. So every
/// ingredient from the model must be found — allowing small OCR typos — in
/// the OCR text, or it's flagged as unconfirmed.
nonisolated struct LabelCrossCheck: Sendable {
    private let normalizedText: String
    private let tokens: Set<String>
    private let characters: Set<Character>

    init(ocr: OCRResult) {
        normalizedText = TextNormalizer.normalize(ocr.text)
        tokens = Set(normalizedText.split(separator: " ").map(String.init))
        characters = Set(normalizedText.filter { !$0.isWhitespace })
    }

    var hasText: Bool { !normalizedText.isEmpty }

    func contains(_ ingredient: String) -> Bool {
        let wanted = TextNormalizer.normalize(ingredient)
        guard !wanted.isEmpty else { return true }
        if normalizedText.contains(wanted) { return true }

        if TextNormalizer.isSpaceless(wanted) {
            // No words to compare: require most of the characters to appear.
            let chars = wanted.filter { !$0.isWhitespace }
            let found = chars.filter { characters.contains($0) }.count
            return Double(found) / Double(max(chars.count, 1)) >= 0.8
        }

        // Compare word by word, tolerating OCR slips like "arachldes".
        let words = wanted.split(separator: " ").map(String.init).filter { $0.count >= 3 }
        guard !words.isEmpty else { return true }
        let found = words.filter { word in
            tokens.contains(word) || tokens.contains { token in
                abs(token.count - word.count) <= 2
                    && Self.editDistance(word, token) <= (word.count >= 7 ? 2 : 1)
            }
        }.count
        return Double(found) / Double(words.count) >= 0.75
    }

    /// Classic Levenshtein distance; inputs are single short words.
    static func editDistance(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs), b = Array(rhs)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var previous = Array(0...b.count)
        var current = [Int](repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            current[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
            }
            swap(&previous, &current)
        }
        return previous[b.count]
    }
}
