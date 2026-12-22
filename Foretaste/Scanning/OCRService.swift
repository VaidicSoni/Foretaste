import CoreGraphics
import Foundation
import Vision

/// Reads text from a photo with Vision, keeping where every word is.
///
/// This is Foretaste's ground truth: whatever the language model says is
/// checked against these words, and the highlight boxes come from here.
nonisolated struct OCRService: Sendable {
    /// Languages printed on the labels Foretaste understands. Vision uses
    /// these to pick its recognition models; automatic detection does the rest.
    private static let languages: [Locale.Language] = [
        "en-US", "fr-FR", "es-ES", "de-DE", "it-IT", "pt-BR", "ja-JP", "zh-Hans"
    ].map { Locale.Language(identifier: $0) }

    @concurrent
    func recognize(in image: CGImage) async -> OCRResult {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        request.recognitionLanguages = Self.languages
        // Ingredient names aren't dictionary words; correction tends to
        // "fix" them into something else ("arachides" → "arcades").
        request.usesLanguageCorrection = false

        guard let observations = try? await request.perform(on: image) else {
            return .empty
        }

        var confidences: [Double] = []
        let lines: [OCRLine] = observations.compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            confidences.append(Double(candidate.confidence))
            let text = candidate.string
            return OCRLine(
                text: text,
                box: Self.topLeft(observation.boundingBox.cgRect),
                words: Self.wordRanges(in: text).compactMap { range in
                    guard let box = candidate.boundingBox(for: range)?.boundingBox.cgRect else { return nil }
                    return OCRWord(text: String(text[range]), box: Self.topLeft(box))
                }
            )
        }

        let confidence = confidences.isEmpty ? 0 : confidences.reduce(0, +) / Double(confidences.count)
        return OCRResult(lines: lines, confidence: confidence)
    }

    /// Vision's origin is bottom-left; SwiftUI's is top-left.
    private static func topLeft(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: 1 - rect.maxY, width: rect.width, height: rect.height)
    }

    /// Word ranges: runs of non-space characters, except that Chinese and
    /// Japanese characters each become their own "word" so a highlight can
    /// cover just 落花生 inside a longer unspaced line.
    private static func wordRanges(in text: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []
        var start: String.Index?
        for index in text.indices {
            let character = text[index]
            if TextNormalizer.isSpaceless(String(character)) {
                if let open = start { ranges.append(open..<index); start = nil }
                ranges.append(index..<text.index(after: index))
            } else if character.isWhitespace {
                if let open = start { ranges.append(open..<index); start = nil }
            } else if start == nil {
                start = index
            }
        }
        if let open = start { ranges.append(open..<text.endIndex) }
        return ranges
    }
}
