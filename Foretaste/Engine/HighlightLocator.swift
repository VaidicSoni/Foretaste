import CoreGraphics
import Foundation

/// Finds where on the photo a matched word is, so the result screen can draw
/// a box around exactly "arachides" rather than the whole label.
nonisolated struct HighlightLocator: Sendable {
    private struct Line: Sendable {
        var normalized: String
        var box: CGRect
        var words: [(normalized: String, box: CGRect)]
    }

    private let lines: [Line]

    init(ocr: OCRResult) {
        lines = ocr.lines.map { line in
            Line(
                normalized: TextNormalizer.normalize(line.text),
                box: line.box,
                words: line.words.map { (TextNormalizer.normalize($0.text), $0.box) }
            )
        }
    }

    /// Boxes for every place `text` appears. Prefers word boxes; falls back
    /// to the whole line when word positions aren't available.
    func boxes(for text: String) -> [CGRect] {
        let key = TextNormalizer.normalize(text)
        guard !key.isEmpty else { return [] }
        var result: [CGRect] = []

        for line in lines where line.normalized.contains(key) {
            if let wordBoxes = wordBoxes(for: key, in: line), !wordBoxes.isEmpty {
                result.append(contentsOf: wordBoxes)
            } else if line.box != .zero {
                result.append(line.box)
            }
        }
        return result
    }

    private func wordBoxes(for key: String, in line: Line) -> [CGRect]? {
        guard !line.words.isEmpty else { return nil }

        // A single word containing the key: "Vollmilchpulver" for "milch".
        let containing = line.words.filter { $0.normalized.contains(key) }.map(\.box)
        if !containing.isEmpty { return containing }

        // The key spans several words ("beurre de cacahuete") or, for CJK,
        // several single-character "words" (落 花 生). Slide a window.
        var found: [CGRect] = []
        for start in line.words.indices {
            var spaced = ""
            var joined = ""
            var box = CGRect.null
            for index in start..<line.words.count {
                let word = line.words[index]
                spaced = spaced.isEmpty ? word.normalized : spaced + " " + word.normalized
                joined += word.normalized
                box = box.union(word.box)
                if spaced == key || joined == key {
                    found.append(box)
                    break
                }
                if spaced.count > key.count && joined.count > key.count { break }
            }
        }
        return found
    }
}
