import Foundation

/// One piece of the label after splitting ("arachides 12%" → "arachides"),
/// with the concepts it was matched to.
nonisolated struct LabelItem: Hashable, Sendable {
    nonisolated enum Statement: String, Hashable, Sendable {
        /// Part of the ingredient list.
        case ingredient
        /// From a "Contains:" line — as certain as an ingredient.
        case contains
        /// From a "May contain" line — cross-contact risk.
        case mayContain
        /// A guess for unlabeled food — never certain.
        case likely
    }

    /// The text as printed (or as guessed, for `likely`).
    var text: String
    var statement: Statement
    var matches: [ConceptMatch]
    /// False when the model reported it but the OCR text doesn't contain it.
    var confirmedOnLabel: Bool

    var isRecognized: Bool { !matches.isEmpty }
}
