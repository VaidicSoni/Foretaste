import CoreGraphics
import Foundation

/// Text found in a photo by Vision, with where each piece sits.
///
/// This is the ground truth the model is checked against, and the source of
/// the highlight boxes. All boxes are normalized (0…1) with the origin at the
/// TOP-left, ready for SwiftUI; `OCRService` converts from Vision's
/// bottom-left origin.
nonisolated struct OCRResult: Codable, Hashable, Sendable {
    var lines: [OCRLine]
    /// Average recognition confidence, 0…1.
    var confidence: Double

    var text: String {
        lines.map(\.text).joined(separator: "\n")
    }

    var isEmpty: Bool {
        lines.allSatisfy { $0.text.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    static let empty = OCRResult(lines: [], confidence: 0)

    /// Builds a result from plain text with no positions — used in tests and
    /// when only text is available.
    init(plainText: String, confidence: Double = 1) {
        lines = plainText
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map { OCRLine(text: String($0), box: .zero, words: []) }
        self.confidence = confidence
    }

    init(lines: [OCRLine], confidence: Double) {
        self.lines = lines
        self.confidence = confidence
    }
}

/// One recognized line of text.
nonisolated struct OCRLine: Codable, Hashable, Sendable {
    var text: String
    var box: CGRect
    /// Word-level pieces with their own boxes, for precise highlights.
    var words: [OCRWord]
}

/// One word (or, for Chinese and Japanese, one character) and its box.
nonisolated struct OCRWord: Codable, Hashable, Sendable {
    var text: String
    var box: CGRect
}
