import CoreGraphics
import Foundation
import Vision

/// Finds the nutrition table in a photo with Vision's document reader.
///
/// Plain text recognition reads a nutrition panel line by line and can
/// separate a number from its row. The document reader keeps the table's
/// rows and cells, so "Sodium | 890mg | 39%" stays together.
nonisolated struct NutritionTableReader: Sendable {
    /// Fewer nutrient rows than this and a "table" is something else on
    /// the pack (a barcode block, a feeding guide).
    private static let minimumNutrientRows = 2

    /// - Parameter fallbackLines: plain OCR lines, used when no table is found.
    @concurrent
    func read(in image: CGImage, fallbackLines: [String]) async -> NutritionTable {
        var request = RecognizeDocumentsRequest()
        request.textRecognitionOptions.useLanguageCorrection = false
        let tables = ((try? await request.perform(on: image)) ?? [])
            .flatMap { $0.document.tables }

        let candidates = tables.map { table in
            let rows = table.rows.map { row in
                row.sorted { $0.columnRange.lowerBound < $1.columnRange.lowerBound }
                    .map { $0.content.text.transcript.trimmingCharacters(in: .whitespacesAndNewlines) }
            }
            return NutritionTable(rows: rows, box: Self.box(around: table.boundingRegion.points))
        }
        if let best = candidates.max(by: { Self.nutrientRowCount($0.rows) < Self.nutrientRowCount($1.rows) }),
           Self.nutrientRowCount(best.rows) >= Self.minimumNutrientRows {
            return best
        }
        return NutritionTable(rows: fallbackLines.map { [$0] }, box: nil)
    }

    static func nutrientRowCount(_ rows: [[String]]) -> Int {
        rows.count { row in
            NutritionParser.segments(of: row.joined(separator: " "))
                .contains { NutritionParser.rowKind(in: NutritionParser.fold($0)) != nil }
        }
    }

    /// The table's outline as a rectangle, flipped to a top-left origin.
    private static func box(around points: [NormalizedPoint]) -> CGRect? {
        guard let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
              let minY = points.map(\.y).min(), let maxY = points.map(\.y).max(),
              maxX > minX, maxY > minY
        else { return nil }
        return CGRect(x: minX, y: 1 - maxY, width: maxX - minX, height: maxY - minY)
    }
}
