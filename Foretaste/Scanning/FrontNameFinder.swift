import CoreGraphics
import Foundation

/// Picks the product's name from a photo of the package front, without AI.
///
/// On a package front the name is printed biggest, so the tallest line of
/// text wins, skipping slogans like "Net Wt" and "Product of".
nonisolated enum FrontNameFinder {
    static func name(in ocr: OCRResult) -> String? {
        let candidates = ocr.lines.filter { line in
            line.text.filter(\.isLetter).count >= 3 && !FallbackParser.isBoilerplate(line.text)
        }
        // Plain text without positions (tests, typed text): the first line.
        guard candidates.contains(where: { $0.box.height > 0 }) else {
            return candidates.first.map { cleaned($0.text) }
        }
        return candidates.max { $0.box.height < $1.box.height }.map { cleaned($0.text) }
    }

    private static func cleaned(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
    }
}
