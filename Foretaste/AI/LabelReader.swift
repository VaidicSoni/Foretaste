import CoreGraphics
import Foundation
import FoundationModels

/// Reads a food photo with the on-device Apple Intelligence model.
///
/// When Vision found text, the model gets ONLY that text, not the photo: it
/// can then only sort words that are really printed into fields, which
/// leaves it less to invent, and it saves the image's share of the small
/// context window for long labels. The photo is sent only when there's
/// little or no text (a plate of food), since then the picture is all there
/// is. Either way the output is only a reading: the safety engine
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

    /// Fewer letters than this and the photo, not the text, is what the
    /// model needs to see.
    static let textOnlyLetterThreshold = 25

    /// - Parameter frontText: text from a separate photo of the package
    ///   front, used only for the product's name.
    @concurrent
    func read(_ image: CGImage, ocr: OCRResult, frontText: String? = nil) async throws -> ParsedFood {
        guard AIAvailability.current.isAvailable else { throw ReadError.unavailable }

        // Label text goes in the prompt, not the instructions: it comes from
        // the outside world and must never be treated as an instruction.
        let recognizedText = String(ocr.text.prefix(3000))
        let front = frontText.map { String($0.prefix(600)) }.flatMap { $0.isEmpty ? nil : $0 }
        let isTextOnly = ocr.text.filter(\.isLetter).count >= Self.textOnlyLetterThreshold

        let session = LanguageModelSession(instructions: Self.instructions)
        let options = GenerationOptions(samplingMode: .greedy)
        let response = if isTextOnly {
            try await session.respond(generating: GeneratedLabel.self, options: options) {
                "This text was recognized on a food package. If it has an ingredient list, copy each ingredient from it. If it is a menu, list the dishes' ingredients."
                "Package text:"
                recognizedText
                if let front {
                    "Text on the front of the package, only for the product's name:"
                    front
                }
            }
        } else {
            try await session.respond(generating: GeneratedLabel.self, options: options) {
                "Read this food photo. If it has an ingredient list, copy each ingredient. If it is one whole food such as a fruit, vegetable or egg, just name it. If it is other food with no label, list its usual ingredients."
                Attachment(image)
                "Text recognized in the photo, for exact spelling:"
                ocr.isEmpty ? "(no text found)" : recognizedText
                if let front {
                    "Text on the front of the package, only for the product's name:"
                    front
                }
            }
        }
        return Self.parsedFood(from: response.content)
    }

    static func parsedFood(from label: GeneratedLabel) -> ParsedFood {
        let source: FoodSource = switch label.kind {
        case .packagedLabel: .packagedLabel
        case .unlabeledFood: .unlabeledFood
        case .wholeFood: .wholeFood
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
