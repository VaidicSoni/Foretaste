import CoreGraphics
import Foundation
import FoundationModels

/// Reads a food photo with the on-device Apple Intelligence model.
///
/// The model sees the image AND the exact OCR text, and is told to copy
/// ingredients as printed. Its output is only a reading: the safety engine
/// cross-checks every ingredient against the OCR text and makes the decision.
nonisolated struct LabelReader: Sendable {
    enum ReadError: Error {
        case unavailable
    }

    private static let instructions = """
        You read photos of food for an allergy assistant. Describe only what is \
        in the photo. Copy ingredient words exactly as printed, in their original \
        language and spelling. Never add ingredients that aren't printed. Never \
        say whether food is safe.
        """

    @concurrent
    func read(_ image: CGImage, ocr: OCRResult) async throws -> ParsedFood {
        guard AIAvailability.current.isAvailable else { throw ReadError.unavailable }

        // The OCR text goes in the prompt, not the instructions: it comes from
        // the outside world and must never be treated as an instruction.
        let recognizedText = ocr.isEmpty ? "(no text found)" : String(ocr.text.prefix(3000))
        let session = LanguageModelSession(instructions: Self.instructions)
        let response = try await session.respond(
            generating: GeneratedLabel.self,
            options: GenerationOptions(samplingMode: .greedy)
        ) {
            "Read this food photo. If it has an ingredient list, copy each ingredient. If it is food with no label, list its usual ingredients."
            Attachment(image)
            "Text recognized in the photo, for exact spelling:"
            recognizedText
        }
        return Self.parsedFood(from: response.content)
    }

    static func parsedFood(from label: GeneratedLabel) -> ParsedFood {
        let source: FoodSource = switch label.kind {
        case .packagedLabel: .packagedLabel
        case .unlabeledFood: .unlabeledFood
        case .menu: .menu
        }
        return ParsedFood(
            name: label.name,
            source: source,
            ingredients: label.ingredients,
            containsStatement: label.containsStatement,
            mayContainStatement: label.mayContainStatement,
            detectedLanguage: label.languageCode,
            legibility: min(max(label.legibility, 0), 1),
            reader: .model
        )
    }
}
