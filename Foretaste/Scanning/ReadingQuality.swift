import Foundation

/// Estimates how cleanly OCR read a block of text by checking whether its
/// words *look* like words.
///
/// Why not Vision's confidence? It's coarse (often exactly 0.3, 0.5 or 1.0)
/// and low for perfectly read Chinese and Japanese. Why not "share of known
/// ingredients"? That measures Foretaste's vocabulary, not the photo: a sharp
/// label full of uncommon ingredients would wrongly count as hard to read.
///
/// A blurry or glary photo produces tell-tale garbage instead: stray symbols
/// ("fl|our"), letters mixed with digits ("su9ar"), long runs of consonants
/// and one-letter fragments. Those are what this measures.
nonisolated enum ReadingQuality {
    /// Too few words to judge; the caller should fall back to other evidence.
    static let minimumWords = 3

    /// Share (0…1) of words that look cleanly read, or nil when there are
    /// fewer than `minimumWords` words to judge.
    static func score(of lines: [String]) -> Double? {
        let words = lines.flatMap { line in
            line.split { $0.isWhitespace || ",;()[]{}、，；（）".contains($0) }
                .map { $0.trimmingCharacters(in: Self.edgePunctuation) }
                .filter { !$0.isEmpty }
        }
        guard words.count >= minimumWords else { return nil }
        let clean = words.filter(looksClean).count
        return Double(clean) / Double(words.count)
    }

    /// Punctuation that legitimately sits at a word's edge ("salt.", "(milk").
    private static let edgePunctuation = CharacterSet(charactersIn: ".:!?\"'“”‘’*-–—/%％。：")

    /// Symbols that real ingredient lists don't use, but OCR noise does.
    private static let noiseSymbols: Set<Character> = ["|", "~", "^", "<", ">", "\\", "_", "=", "@", "#", "{", "}", "¬", "¦"]

    private static let vowels: Set<Character> = Set("aeiouyàáâäãåèéêëìíîïòóôöõùúûüÿæœ")

    static func looksClean(_ word: String) -> Bool {
        if word.contains(where: noiseSymbols.contains) { return false }
        // Chinese, Japanese and Thai: no word shapes to check, and Vision
        // doesn't emit Latin-style noise inside them.
        if TextNormalizer.isSpaceless(word) { return true }

        let lower = word.lowercased()
        let letters = lower.filter(\.isLetter)
        let digits = lower.filter(\.isNumber)

        // Numbers, amounts ("12", "2.5", "355") and joining marks ("&", "+")
        // are fine; the noise symbols were rejected above.
        if letters.isEmpty { return true }
        // A lone letter is usually a fragment of a broken word ("fl o ur").
        // "a" and "y"/"e"/"o" are real words in the label languages.
        if letters.count == 1 && digits.isEmpty { return "aeoyà".contains(lower) }

        if !digits.isEmpty {
            // Letters and digits together are only normal in codes and
            // amounts: E-numbers ("e322"), vitamins ("b12", "d3"),
            // colours ("red40" after OCR drops a space) and units ("12g").
            return lower.wholeMatch(of: /[a-z]{1,4}-?\d{1,4}[a-z]?/) != nil
                || lower.wholeMatch(of: /\d+(?:[.,]\d+)?[a-z]{1,3}/) != nil
        }

        // A long word with no vowels is almost always OCR noise ("rnnrlk"),
        // but short all-consonant abbreviations are real ("BHT", "TBHQ", "MSG").
        if letters.count >= 5 && !letters.contains(where: vowels.contains) { return false }
        return true
    }
}
