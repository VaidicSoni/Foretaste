import CoreGraphics
import Foundation

/// Photo in, verdicts out:
/// OCR → (Apple Intelligence reader | rule-based parser | dish guess) → SafetyEngine.
///
/// Every step has an offline, no-AI path, so a scan always produces a result.
nonisolated struct ScanPipeline: Sendable {
    let graph: IngredientGraph
    let dishes: DishCatalog

    private let ocrService = OCRService()
    private let classifier = FoodClassifier()
    private let labelReader = LabelReader()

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
        let ocr = await ocrService.recognize(in: image)
        let parsed = FallbackParser(graph: graph).parse(ocr)
        let letterCount = ocr.text.filter(\.isLetter).count

        var food: ParsedFood
        var method: ScanResult.ReadMethod

        if useAI, let read = try? await labelReader.read(image, ocr: ocr) {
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

        let assessment = SafetyEngine(graph: graph).evaluate(food, for: people, ocr: ocr)
        return ScanResult(image: image, ocr: ocr, assessment: assessment, readMethod: method)
    }

    private func guessDish(in image: CGImage, hint: String?) async -> ParsedFood {
        if let hint, let dish = dishes.dish(id: hint) {
            return dishes.parsedFood(for: dish)
        }
        let labels = await classifier.classify(image)
        if let dish = dishes.dish(matchingClassifications: labels) {
            return dishes.parsedFood(for: dish)
        }
        // Nothing recognizable: no guesses, just an honest "unverified".
        return ParsedFood(name: "Unlabeled food", source: .unlabeledFood, ingredients: [], reader: .rules)
    }
}
