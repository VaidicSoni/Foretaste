import CoreGraphics
import Foundation
import NaturalLanguage

/// Builds a `ParsedFood` from OCR text with plain rules — no AI.
///
/// Used when Apple Intelligence is unavailable (or switched off in Settings),
/// so Foretaste works on any device. It finds the ingredient list by its
/// header in several languages, then pulls out "contains" and "may contain" lines.
nonisolated struct FallbackParser: Sendable {
    let graph: IngredientGraph

    /// Text that marks the end of an ingredient list (nutrition panel,
    /// storage, dates…). Normalized, so accents and case don't matter.
    private static let stopMarkers: [String] = [
        "nutrition", "nutritionnel", "nutricional", "nahrwert", "valori nutrizionali",
        "energy", "best before", "use by", "a consommer", "consumir preferentemente",
        "mindestens haltbar", "da consumarsi", "store in", "keep refrigerated", "conserver",
        "net wt", "net weight", "poids net", "peso neto", "nettogewicht", "peso netto", "fl oz",
        "栄養成分", "内容量", "賞味期限", "保存方法", "营养成分", "净含量", "保质期", "贮存条件"
    ].map(TextNormalizer.normalize)

    func parse(_ ocr: OCRResult) -> ParsedFood {
        let lines = ocr.lines.map(\.text).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let normalizedLines = lines.map(TextNormalizer.normalize)

        var ingredientText: [String] = []
        var contains: [String] = []
        var mayContain: [String] = []

        let header = findHeader(in: lines, normalized: normalizedLines)
        let headerIndex = header?.index

        if let header {
            // The header line usually continues with the first ingredients.
            ingredientText.append(header.rest)
            var index = header.index + 1
            while index < lines.count {
                let normalized = normalizedLines[index]
                if Self.stopMarkers.contains(where: normalized.contains) { break }
                if isStatement(normalized) { break }
                ingredientText.append(lines[index])
                index += 1
            }
        }

        // "Contains" and "may contain" lines can appear anywhere on the pack.
        for (line, normalized) in zip(lines, normalizedLines) {
            if graph.mayContainPhrases.contains(where: normalized.contains) {
                mayContain.append(line)
            } else if graph.containsPhrases.contains(where: { startsWithPhrase(normalized, $0) }) {
                contains.append(line)
            }
        }

        let source: FoodSource
        if headerIndex == nil {
            // No ingredient list: most likely the front of the package. Keep
            // only lines naming something Foretaste knows, so "Peanut Butter
            // Cups" is still flagged but slogans aren't read as ingredients.
            source = .packageFront
            ingredientText = lines.filter { line in
                !mayContain.contains(line) && !contains.contains(line) && !graph.matches(in: line).isEmpty
            }
        } else {
            source = .packagedLabel
        }

        let joined = Self.joinWrapped(ingredientText)
        return ParsedFood(
            name: productName(from: ocr, before: headerIndex, ingredients: joined),
            source: source,
            ingredients: joined.isEmpty ? [] : [joined],
            containsStatement: contains,
            mayContainStatement: mayContain,
            detectedLanguage: Self.language(of: joined.isEmpty ? ocr.text : joined),
            legibility: legibility(of: ocr, ingredientText: ingredientText, hasHeader: headerIndex != nil),
            reader: .rules
        )
    }

    /// How clearly the photo was read, 0…1.
    ///
    /// Takes the best of three signals, because each one alone undersells a
    /// good photo: Vision's confidence (coarse, low for CJK), the share of
    /// words that look cleanly read, and the share of pieces that are known
    /// ingredients. Unknown-but-sharp words lower none of these to "hard to
    /// read"; they're reported as "Unrecognized" instead.
    func legibility(of ocr: OCRResult, ingredientText: [String], hasHeader: Bool) -> Double {
        // Judge the ingredient list when there is one; otherwise the whole photo.
        let judged = hasHeader ? ingredientText : ocr.lines.map(\.text)
        let quality = ReadingQuality.score(of: judged) ?? 0
        let recognized = hasHeader ? recognizedFraction(of: ingredientText) : 0
        return max(ocr.confidence, quality, recognized)
    }

    /// Joins ingredient lines, re-joining words hyphenated across a line
    /// break ("nia-" + "cin" → "niacin") so they aren't reported as unknown.
    static func joinWrapped(_ lines: [String]) -> String {
        var result = ""
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            if result.hasSuffix("-"), let first = line.first, first.isLowercase {
                result.removeLast()
                result += line
            } else {
                result += result.isEmpty ? line : " " + line
            }
        }
        return result
    }

    /// The ingredient-list header and the text after it on the same line.
    ///
    /// Usually the header starts a line, but photos often catch it mid-line
    /// ("Allergy advice… INGREDIENTS: wheat flour…"), so a header followed
    /// by a colon is accepted anywhere.
    private func findHeader(in lines: [String], normalized: [String]) -> (index: Int, rest: String)? {
        for (index, line) in lines.enumerated() {
            if graph.ingredientHeaders.contains(where: { startsWithPhrase(normalized[index], $0) }) {
                return (index, stripHeader(from: line))
            }
            for header in graph.ingredientHeaders {
                if let rest = textAfterHeaderColon(header, in: line) {
                    return (index, rest)
                }
            }
        }
        return nil
    }

    /// "Keep dry. INGREDIENTS: sugar" with header "ingredient" → "sugar".
    /// Headers are stored normalized (no accents, plural trimmed), so the
    /// search ignores case and accents and allows a short plural ending.
    private func textAfterHeaderColon(_ header: String, in line: String) -> String? {
        var searchStart = line.startIndex
        while let found = line.range(of: header, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                                     range: searchStart..<line.endIndex) {
            searchStart = found.upperBound
            // Whole word on the left for spaced languages ("Allergen" ≠ "gen").
            if !TextNormalizer.isSpaceless(header), found.lowerBound > line.startIndex,
               line[line.index(before: found.lowerBound)].isLetter {
                continue
            }
            var cursor = found.upperBound
            var suffixLetters = 0
            while cursor < line.endIndex, line[cursor].isLetter, suffixLetters < 2 {
                cursor = line.index(after: cursor)
                suffixLetters += 1
            }
            while cursor < line.endIndex, line[cursor] == " " { cursor = line.index(after: cursor) }
            if cursor < line.endIndex, line[cursor] == ":" || line[cursor] == "：" {
                return String(line[line.index(after: cursor)...]).trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }

    // MARK: - Helpers

    /// Share of ingredient pieces that match a known concept (0 when empty).
    private func recognizedFraction(of lines: [String]) -> Double {
        let pieces = lines.flatMap(IngredientSplitter.split)
            .filter { !IngredientSplitter.isFiller(TextNormalizer.normalize($0)) }
        guard !pieces.isEmpty else { return 0 }
        let recognized = pieces.filter { !graph.matches(in: $0).isEmpty }.count
        return Double(recognized) / Double(pieces.count)
    }

    private func isStatement(_ normalized: String) -> Bool {
        graph.mayContainPhrases.contains(where: normalized.contains)
            || graph.containsPhrases.contains { startsWithPhrase(normalized, $0) }
    }

    /// True when `line` starts with `phrase` (whole words for spaced languages).
    private func startsWithPhrase(_ line: String, _ phrase: String) -> Bool {
        guard line.hasPrefix(phrase) else { return false }
        if TextNormalizer.isSpaceless(phrase) { return true }
        let rest = line.dropFirst(phrase.count)
        return rest.isEmpty || rest.first == " "
    }

    /// "INGREDIENTS: wheat flour, sugar" → "wheat flour, sugar".
    private func stripHeader(from line: String) -> String {
        if let colon = line.firstIndex(where: { $0 == ":" || $0 == "：" }) {
            return String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
        }
        // No colon: drop the first word (the header itself).
        let parts = line.split(separator: " ", maxSplits: 1)
        return parts.count > 1 ? String(parts[1]) : ""
    }

    /// The product name is usually the biggest text above the ingredient list,
    /// skipping origin, weight and company lines ("PRODUCT OF INDIA").
    private func productName(from ocr: OCRResult, before headerIndex: Int?, ingredients: String) -> String {
        let candidates = ocr.lines.prefix(headerIndex ?? min(3, ocr.lines.count))
            .filter { $0.text.contains { $0.isLetter } && !Self.isBoilerplate($0.text) }
        if let tallest = candidates.max(by: { $0.box.height < $1.box.height }) {
            return tallest.text.trimmingCharacters(in: .whitespaces)
        }
        // A one-ingredient product is named by it: "INGREDIENTS: GHEE" → "GHEE".
        let pieces = IngredientSplitter.split(ingredients)
        if pieces.count == 1, let only = pieces.first { return only }
        return "Scanned label"
    }

    /// Packaging text that's never the product's name.
    private static let boilerplatePhrases: [String] = [
        "product of", "produce of", "made in", "produced in", "packed in", "packed by", "manufactured",
        "distributed", "imported", "marketed by", "net wt", "net weight", "net content", "nutrition",
        "serving", "calories", "keep refrigerated", "store in", "best before", "best by", "use by",
        "www", "com", "barcode", "produit de", "fabrique en", "hecho en", "producto de", "hergestellt",
        "prodotto in", "原産国", "製造者", "原产地", "生产商"
    ].map(TextNormalizer.normalize)

    static func isBoilerplate(_ line: String) -> Bool {
        let normalized = TextNormalizer.normalize(line)
        return boilerplatePhrases.contains { phrase in
            TextNormalizer.isSpaceless(phrase)
                ? normalized.contains(phrase)
                : (" " + normalized + " ").contains(" " + phrase + " ")
        }
    }

    static func language(of text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage?.rawValue ?? "und"
    }
}
