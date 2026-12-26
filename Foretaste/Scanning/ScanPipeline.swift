import CoreGraphics
import Foundation

/// Photos in, verdicts out:
/// OCR → (Apple Intelligence reader | rule-based parser | dish guess) → SafetyEngine.
///
/// A scan can have up to three photos: the ingredient list, the package
/// front (for the name) and the nutrition panel. Each is read on its own,
/// so no single model request has to fit several photos.
///
/// Every step has an offline, no-AI path, so a scan always produces a result.
nonisolated struct ScanPipeline: Sendable {
    let graph: IngredientGraph
    let dishes: DishCatalog

    private let ocrService = OCRService()
    private let classifier = FoodClassifier()
    private let labelReader = LabelReader()
    private let tableReader = NutritionTableReader()
    private let nutritionReader = NutritionReader()

    /// Fewer letters than this and the photo is treated as food with no label.
    private static let unlabeledLetterThreshold = 25

    /// - Parameters:
    ///   - useAI: false forces the no-AI path (Settings toggle, demo step).
    ///   - dishHint: a dish id from `common_dishes.json`, used by the bundled
    ///     demo photos so the no-label demo works the same on every device.
    @concurrent
    func scan(
        _ image: CGImage,
        people: [PersonProfile],
        useAI: Bool,
        dishHint: String? = nil
    ) async -> ScanResult {
        await scan(ScanPhotos(ingredients: image), people: people, useAI: useAI, dishHint: dishHint)
    }

    @concurrent
    func scan(
        _ photos: ScanPhotos,
        people: [PersonProfile],
        useAI: Bool,
        dishHint: String? = nil
    ) async -> ScanResult {
        let image = photos.ingredients
        // Text recognition on every photo at once.
        async let ingredientText = ocrService.recognize(in: image)
        async let frontText = recognize(photos.front)
        async let nutritionText = recognize(photos.nutrition)
        let ocr = await ingredientText
        let frontOCR = await frontText
        let frontName = frontOCR.flatMap(FrontNameFinder.name(in:))

        var parsed = FallbackParser(graph: graph).parse(ocr)
        if let frontName { parsed.name = frontName }
        let letterCount = ocr.text.filter(\.isLetter).count

        var food: ParsedFood
        var method: ScanResult.ReadMethod

        if useAI, var read = try? await labelReader.read(image, ocr: ocr, frontText: frontOCR?.text) {
            if !ocr.isEmpty {
                // The model's own legibility score is a guess about itself;
                // judge the photo by what OCR actually read instead.
                read.legibility = parsed.legibility
                // No ingredient header anywhere in the text: the model is
                // looking at the front of the pack, and any "ingredients" it
                // lists beyond what's printed are its guesses.
                if read.source == .packagedLabel && parsed.source == .packageFront {
                    read.source = .packageFront
                }
            }
            read.name = Self.productName(read.name, ingredients: read.ingredients, fallback: parsed.name)
            food = read
            method = .appleIntelligence
            // If the model missed an ingredient list the rules found, keep
            // the rules' reading: never let the model shrink what we check.
            if read.source == .packagedLabel && read.ingredients.isEmpty && !parsed.ingredients.isEmpty {
                food = parsed
                method = .textRecognition
            }
        } else if parsed.ingredients.isEmpty && letterCount < Self.unlabeledLetterThreshold {
            food = await guessDish(in: image, hint: dishHint)
            method = .dishGuess
        } else {
            food = parsed
            method = .textRecognition
        }

        var table: NutritionTable?
        if let nutritionImage = photos.nutrition {
            let lines = (await nutritionText)?.lines.map(\.text) ?? []
            let read = await readNutrition(in: nutritionImage, fallbackLines: lines, useAI: useAI)
            food.nutrition = read.nutrition
            table = read.table
        }

        let assessment = SafetyEngine(graph: graph).evaluate(food, for: people, ocr: ocr)
        // Checked after the engine, which only accepts a whole food it knows.
        if assessment.food.source == .wholeFood { method = .wholeFood }
        return ScanResult(
            image: image, ocr: ocr, assessment: assessment, readMethod: method,
            frontImage: photos.front, nutritionImage: photos.nutrition, nutritionTableBox: table?.box
        )
    }

    /// Vision finds the table; the rules read it; the model (if allowed)
    /// reads the cropped table too, and only its amounts that are printed
    /// in the table are used.
    private func readNutrition(
        in image: CGImage,
        fallbackLines: [String],
        useAI: Bool
    ) async -> (nutrition: Nutrition, table: NutritionTable) {
        let table = await tableReader.read(in: image, fallbackLines: fallbackLines)
        let rules = NutritionParser().parse(rows: table.rows)
        let model = useAI ? try? await nutritionReader.read(table, in: image) : nil
        return (rules.merged(with: model), table)
    }

    /// Concepts a photo can show on its own as a plain whole food.
    private static let wholeFoodConcepts: Set<String> = ["fruit", "vegetables", "grapefruit", "egg"]

    /// Without Apple Intelligence: Vision's classifier says "banana", which
    /// is checked as a banana rather than guessed at. Only its top few
    /// answers count, and dishes (an apple pie) were already matched first.
    func wholeFood(from labels: [String]) -> ParsedFood? {
        for label in labels.prefix(3) {
            let text = label.replacingOccurrences(of: "_", with: " ")
            let matches = graph.matches(in: text)
            guard matches.count == 1, let match = matches.first,
                  Self.wholeFoodConcepts.contains(match.conceptID)
            else { continue }
            return ParsedFood(name: text.capitalized, source: .wholeFood, ingredients: [text], reader: .rules)
        }
        return nil
    }

    private func recognize(_ image: CGImage?) async -> OCRResult? {
        guard let image else { return nil }
        return await ocrService.recognize(in: image)
    }

    /// Checks an ingredient list someone typed or pasted (no camera, a
    /// shiny label, or a list copied from a shop's website).
    ///
    /// The text goes straight to the engine as the "label text" too, so
    /// every ingredient is confirmed against what was typed, and "Contains"
    /// or "May contain" sentences inside it are still found.
    /// - Parameter image: a picture of the typed text, shown on the result
    ///   screen in place of a photo.
    func check(typed text: String, name: String, people: [PersonProfile], image: CGImage) -> ScanResult {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let food = ParsedFood(
            name: trimmedName.isEmpty ? "Typed ingredients" : trimmedName,
            ingredients: Self.sentences(in: text)
        )
        let assessment = SafetyEngine(graph: graph).evaluate(food, for: people, ocr: OCRResult(plainText: text))
        return ScanResult(image: image, ocr: OCRResult(plainText: text), assessment: assessment, readMethod: .typed)
    }

    /// Splits typed text at line breaks and sentence ends, so "…, salt. May
    /// contain tree nuts." doesn't read "salt" as part of the warning.
    /// A full stop only ends a sentence when a space or line break follows,
    /// so "1.5%" stays whole.
    static func sentences(in text: String) -> [String] {
        text.split(separator: /\.\s+|\n+/)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    /// The model sometimes names a back-of-pack photo after its first
    /// ingredient ("Organic pasteurized nonfat milk" for a yogurt). That's
    /// only a mistake when there are other ingredients: a one-ingredient
    /// product (ghee, honey, olive oil) is rightly named after it. Origin and
    /// company lines ("Product of India") are never names either.
    static func productName(_ name: String, ingredients: [String], fallback: String) -> String {
        let pieces = ingredients.flatMap(IngredientSplitter.split).map(TextNormalizer.normalize)
        func isUsable(_ text: String) -> Bool {
            let normalized = TextNormalizer.normalize(text)
            guard !normalized.isEmpty, !FallbackParser.isBoilerplate(text) else { return false }
            return pieces.count < 2 || !pieces.contains(normalized)
        }
        if isUsable(name) { return name }
        if isUsable(fallback) { return fallback }
        return "Scanned label"
    }

    private func guessDish(in image: CGImage, hint: String?) async -> ParsedFood {
        if let hint, let dish = dishes.dish(id: hint) {
            return dishes.parsedFood(for: dish)
        }
        let labels = await classifier.classify(image)
        if let dish = dishes.dish(matchingClassifications: labels) {
            return dishes.parsedFood(for: dish)
        }
        if let food = wholeFood(from: labels) { return food }
        // Nothing recognizable: no guesses, just an honest "unverified".
        return ParsedFood(name: "Unlabeled food", source: .unlabeledFood, ingredients: [], reader: .rules)
    }
}
