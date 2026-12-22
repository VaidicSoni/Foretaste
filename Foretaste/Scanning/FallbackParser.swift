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

        let headerIndex = normalizedLines.firstIndex { line in
            graph.ingredientHeaders.contains { startsWithPhrase(line, $0) }
        }

        if let headerIndex {
            // The header line itself usually continues with the first ingredients.
            ingredientText.append(stripHeader(from: lines[headerIndex]))
            var index = headerIndex + 1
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

        // Legibility: Vision's confidence numbers are coarse (and lower for
        // Chinese and Japanese even when the text is read perfectly), so
        // recognizing most pieces as known ingredients also counts as proof
        // the label was read well.
        var legibility = max(ocr.confidence, recognizedFraction(of: ingredientText))
        if headerIndex == nil {
            // No header found: fall back to every line that mentions a known
            // ingredient, and mark the result unverified.
            ingredientText = lines.filter { line in
                !mayContain.contains(line) && !contains.contains(line) && !graph.matches(in: line).isEmpty
            }
            legibility = min(legibility, 0.6)
        }

        let joined = ingredientText.joined(separator: " ")
        return ParsedFood(
            name: productName(from: ocr, before: headerIndex),
            source: .packagedLabel,
            ingredients: joined.isEmpty ? [] : [joined],
            containsStatement: contains,
            mayContainStatement: mayContain,
            detectedLanguage: Self.language(of: joined.isEmpty ? ocr.text : joined),
            legibility: legibility,
            reader: .rules
        )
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

    /// The product name is usually the biggest text above the ingredient list.
    private func productName(from ocr: OCRResult, before headerIndex: Int?) -> String {
        let candidates = ocr.lines.prefix(headerIndex ?? min(3, ocr.lines.count))
            .filter { $0.text.contains { $0.isLetter } }
        let tallest = candidates.max { $0.box.height < $1.box.height }
        return tallest?.text.trimmingCharacters(in: .whitespaces) ?? "Scanned label"
    }

    static func language(of text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage?.rawValue ?? "und"
    }
}
