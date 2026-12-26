import Foundation

/// Reads a nutrition panel's rows into numbers, with no AI.
///
/// Rows come from Vision's table reader (one string per cell) or, if no
/// table was found, from plain text lines. Works with US "Nutrition Facts"
/// panels (per serving, with % Daily Value) and European tables (per 100 g,
/// with "Salt" instead of sodium) in English, French, German, Spanish and Italian.
nonisolated struct NutritionParser: Sendable {
    /// Keywords for each nutrient's row label, checked in this order so the
    /// more specific row wins: "Saturated fat" before "Fat", "Added sugars"
    /// before "Sugars". Matched as whole words on accent-free lowercase text.
    private static let keywords: [(Nutrient, [String])] = [
        (.addedSugars, ["added sugar", "added sugars", "incl added", "includes added", "sucres ajoutes", "azucares anadidos"]),
        (.saturatedFat, ["saturated", "saturated fat", "sat fat", "saturates", "gesattigte", "satures", "saturi", "saturados", "saturadas"]),
        (.calories, ["calories", "calorie", "energy", "energie", "energia", "brennwert", "valeur energetique", "valore energetico", "valor energetico"]),
        (.totalFat, ["total fat", "fat", "fett", "matieres grasses", "lipides", "grassi", "grasas"]),
        (.sodium, ["sodium", "natrium", "sodio"]),
        (.potassium, ["potassium", "kalium", "potasio"]),
        (.totalCarbohydrate, ["carbohydrate", "carbohydrates", "total carb", "carb", "glucides", "kohlenhydrate", "carboidrati", "hidratos de carbono", "carbohidratos"]),
        (.totalSugars, ["sugars", "sugar", "total sugars", "sucres", "zucker", "zuccheri", "azucares"]),
        (.protein, ["protein", "proteins", "proteines", "eiweiss", "proteine", "proteinas"]),
    ]

    /// European labels give salt, not sodium.
    private static let saltWords = ["salt", "sel", "salz", "sale", "sal"]

    /// Rows that mention a nutrient word but aren't that nutrient.
    /// The footnote ("…2,000 calories a day…") isn't a nutrient row either.
    private static let skipWords = ["from fat", "trans", "sugar alcohol", "polyols", "polyunsaturated",
                                    "monounsaturated", "cholesterol", "fiber", "fibre", "diet", "a day",
                                    "daily value", "contributes"]

    private static let servingWords = ["serving", "portion", "porcion", "porzione", "daily value", "% dv"]

    func parse(rows: [[String]]) -> Nutrition {
        let segments = rows.flatMap { row in Self.segments(of: row.joined(separator: " ")) }
        let allText = Self.fold(segments.joined(separator: "\n"))

        let isPer100 = allText.contains(/100\s?(g|ml)\b/) && !allText.contains("daily value")
        // Some European tables put "per portion" before "per 100 g"; take
        // the per-100 column wherever it is, since the thresholds are per 100.
        let per100Column = isPer100 ? Self.per100ColumnIndex(in: segments) : 0

        var amounts: [Nutrient: NutrientAmount] = [:]
        var servingSize: String?

        for segment in segments {
            let folded = Self.fold(segment)
            // Kept as printed, apart from a leading colon.
            if servingSize == nil, let range = segment.range(of: "serving size", options: .caseInsensitive) {
                let rest = segment[range.upperBound...].trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: ":")))
                if !rest.isEmpty { servingSize = rest }
            }
            guard let row = Self.rowKind(in: folded) else { continue }
            let numbers = Self.numbers(in: folded)
            guard var reading = Self.reading(for: row.nutrient, numbers: numbers, column: per100Column,
                                             isSalt: row.isSalt) else { continue }
            if isPer100 { reading.percentDailyValue = nil }
            // A real sodium row beats sodium worked out from salt.
            if let existing = amounts[reading.nutrient], !(existing.isFromSalt && !reading.isFromSalt) { continue }
            amounts[reading.nutrient] = reading
        }

        let ordered = Nutrient.allCases.compactMap { amounts[$0] }
        return Nutrition(basis: isPer100 ? .per100 : .perServing, servingSize: servingSize,
                         amounts: ordered, reader: .rules)
            .withComputedDailyValues()
    }

    /// Convenience for plain text: one row per line.
    func parse(text: String) -> Nutrition {
        parse(rows: text.split(whereSeparator: \.isNewline).map { [String($0)] })
    }

    // MARK: - Pieces

    /// A number as printed, with its unit.
    struct PrintedNumber: Equatable {
        var value: Double
        /// "g", "mg", "mcg", "kcal", "kj", "%", or "" when none was printed.
        var unit: String
    }

    /// Splits a line that holds several nutrients ("Total Fat 8g 10% Sodium
    /// 160mg 7%", or the linear "…, Sat. Fat 1g, Sodium 95mg…") into one
    /// piece per nutrient: after a percentage, and at a comma or semicolon
    /// followed by a word. Decimal commas ("3,1 g") are kept.
    static func segments(of line: String) -> [String] {
        var pieces: [String] = []
        var current: [Substring] = []
        for word in line.split(separator: " ", omittingEmptySubsequences: true) {
            if let previous = current.last, word.first?.isLetter == true,
               previous.hasSuffix("%") || previous.hasSuffix("%)") || previous.hasSuffix(",") || previous.hasSuffix(";") {
                pieces.append(current.joined(separator: " "))
                current = []
            }
            current.append(word)
        }
        if !current.isEmpty { pieces.append(current.joined(separator: " ")) }
        return pieces
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " ,;")) }
            .filter { !$0.isEmpty }
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacingOccurrences(of: "ß", with: "ss")
    }

    /// Which nutrient a row is about. `isSalt` when it's a European "Salt"
    /// row, which is converted to sodium.
    static func rowKind(in folded: String) -> (nutrient: Nutrient, isSalt: Bool)? {
        let words = " " + folded.map { $0.isLetter || $0 == "%" ? $0 : " " }.split(separator: " ").joined(separator: " ") + " "
        if skipWords.contains(where: { words.contains(" \($0) ") }) { return nil }
        if saltWords.contains(where: { words.contains(" \($0) ") }) && !words.contains(" sodium ") {
            return (.sodium, true)
        }
        for (nutrient, names) in keywords where names.contains(where: { words.contains(" \($0) ") }) {
            return (nutrient, false)
        }
        return nil
    }

    /// Every number in the text, with the unit printed right after it.
    /// "0,5 g" reads as 0.5; "<1g" reads as 1 (the most it could be).
    static func numbers(in folded: String) -> [PrintedNumber] {
        folded.matches(of: /(\d+(?:[.,]\d+)?)\s?(mg|mcg|µg|g|kcal|kj|cal|%)?(?![a-z])/).compactMap { match in
            let digits = match.output.1.replacingOccurrences(of: ",", with: ".")
            guard let value = Double(digits) else { return nil }
            return PrintedNumber(value: value, unit: String(match.output.2 ?? ""))
        }
    }

    /// Picks the amount and % Daily Value for one nutrient's row.
    /// - Parameter column: which amount to take when the row has several
    ///   (per 100 g and per portion).
    ///   - isSalt: the row is "Salt"; 1 g of salt holds 400 mg of sodium.
    static func reading(for nutrient: Nutrient, numbers: [PrintedNumber], column: Int,
                        isSalt: Bool = false) -> NutrientAmount? {
        let percent = numbers.first { $0.unit == "%" }?.value

        if nutrient == .calories {
            // "Energy 1046 kJ / 250 kcal" → 250; "Calories 190" → 190.
            let kcal = numbers.filter { $0.unit == "kcal" || $0.unit == "cal" }
            let bare = numbers.filter { $0.unit.isEmpty }
            guard let value = (kcal.count > column ? kcal[column] : kcal.first ?? bare.first)?.value else { return nil }
            return NutrientAmount(nutrient: .calories, amount: value, percentDailyValue: nil)
        }

        let masses = numbers.filter { ["g", "mg", "mcg", "µg"].contains($0.unit) }
        guard let mass = masses.count > column ? masses[column] : masses.first else {
            return percent.map { NutrientAmount(nutrient: nutrient, amount: nil, percentDailyValue: $0) }
        }
        let grams = switch mass.unit {
        case "mg": mass.value / 1000
        case "mcg", "µg": mass.value / 1_000_000
        default: mass.value
        }
        if isSalt {
            return NutrientAmount(nutrient: .sodium, amount: (grams * 400).rounded(),
                                  percentDailyValue: nil, isFromSalt: true)
        }
        return NutrientAmount(
            nutrient: nutrient,
            amount: nutrient.unit == "mg" ? (grams * 1000).rounded() : grams,
            percentDailyValue: percent
        )
    }

    /// Which amount column holds "per 100 g" in a table whose header lists
    /// per portion first. 0 when per 100 g comes first (the usual order).
    private static func per100ColumnIndex(in segments: [String]) -> Int {
        for segment in segments.prefix(6) {
            let folded = fold(segment)
            guard let per100 = folded.firstMatch(of: /100\s?(g|ml)\b/)?.range,
                  let portion = servingWords.compactMap({ folded.range(of: $0) }).first
            else { continue }
            return portion.lowerBound < per100.lowerBound ? 1 : 0
        }
        return 0
    }
}
