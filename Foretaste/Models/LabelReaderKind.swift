import Foundation

/// Which reader turned the photo into a `ParsedFood`.
///
/// Model output must be cross-checked against the OCR text; the rule-based
/// reader builds its result from OCR text directly, so there is nothing to check.
nonisolated enum LabelReaderKind: String, Codable, Sendable {
    /// Apple Intelligence (Foundation Models) read the image.
    case model
    /// Vision OCR plus Foretaste's own rules read the text.
    case rules
}
