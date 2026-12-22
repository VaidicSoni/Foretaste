import Foundation

/// Turns label text and graph aliases into one comparable form.
///
/// Labels are messy: "ARACHIDES", "Arachides", "arachides," and OCR's
/// "E 951" should all match their alias. Both sides go through exactly the same
/// steps, so the rules only need to be consistent, not linguistically perfect.
nonisolated enum TextNormalizer {
    /// Normalizes text for matching:
    /// 1. Expands ligatures (œ → oe) that diacritic folding doesn't touch.
    /// 2. Folds case, accents and full-width characters ("Cacahuète" → "cacahuete").
    /// 3. Replaces punctuation with spaces and collapses runs of whitespace.
    /// 4. Joins E-numbers split by OCR ("e 951" → "e951").
    /// 5. Trims a simple trailing plural "s" on Latin words ("peanuts" → "peanut").
    static func normalize(_ text: String) -> String {
        let expanded = text
            .replacingOccurrences(of: "œ", with: "oe")
            .replacingOccurrences(of: "Œ", with: "oe")
            .replacingOccurrences(of: "æ", with: "ae")
            .replacingOccurrences(of: "Æ", with: "ae")
            .replacingOccurrences(of: "ß", with: "ss")

        let folded = expanded.folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
            locale: nil
        )

        // Keep letters and digits; everything else separates words.
        let cleaned = String(folded.map { $0.isLetter || $0.isNumber ? $0 : " " })
        let tokens = cleaned.split(separator: " ").map(String.init)

        var result: [String] = []
        var index = 0
        while index < tokens.count {
            let token = tokens[index]
            // "e 951" / "e-951" → "e951" so E-numbers match however they're printed.
            if token == "e", index + 1 < tokens.count, isENumberTail(tokens[index + 1]) {
                result.append("e" + tokens[index + 1])
                index += 2
                continue
            }
            result.append(trimPlural(token))
            index += 1
        }
        return result.joined(separator: " ")
    }

    /// True when the text is written in a script that doesn't put spaces
    /// between words (Chinese, Japanese, Thai). Such aliases must be matched
    /// as plain substrings because there are no word boundaries to check.
    static func isSpaceless(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            switch scalar.value {
            case 0x3040...0x30FF,   // Hiragana, Katakana
                 0x3400...0x4DBF,   // CJK Extension A
                 0x4E00...0x9FFF,   // CJK Unified Ideographs
                 0xF900...0xFAFF,   // CJK Compatibility Ideographs
                 0x0E00...0x0E7F:   // Thai
                true
            default:
                false
            }
        }
    }

    // MARK: - Private

    /// "951", "150d", "500ii" — the part after "E" in an E-number.
    private static func isENumberTail(_ token: String) -> Bool {
        guard let first = token.first, first.isASCII, first.isNumber else { return false }
        let digits = token.prefix { $0.isASCII && $0.isNumber }
        return (3...4).contains(digits.count)
    }

    /// Drops one trailing "s" from plain Latin words longer than 3 letters.
    /// Deliberately simple: it only has to treat aliases and label text alike.
    private static func trimPlural(_ token: String) -> String {
        guard token.count > 3,
              token.hasSuffix("s"),
              !token.hasSuffix("ss"),
              token.allSatisfy({ $0.isASCII && $0.isLetter })
        else { return token }
        return String(token.dropLast())
    }
}
