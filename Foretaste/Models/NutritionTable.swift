import CoreGraphics
import Foundation

/// A nutrition panel as Vision laid it out: rows of cells, and where the
/// table sits in the photo.
nonisolated struct NutritionTable: Hashable, Sendable {
    /// Each row's cells, left to right. When Vision found no table, each
    /// row is one line of plain text.
    var rows: [[String]]
    /// Normalized, top-left origin. Nil when no table was found.
    var box: CGRect?

    /// Every cell, one row per line with " | " between cells, so a row's
    /// numbers stay next to its name when given to the model.
    var text: String {
        rows.map { $0.joined(separator: " | ") }.joined(separator: "\n")
    }

    static let empty = NutritionTable(rows: [], box: nil)
}
