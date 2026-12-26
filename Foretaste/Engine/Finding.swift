import CoreGraphics
import Foundation

/// One reason a food matters (or might matter) for one person.
nonisolated struct Finding: Hashable, Identifiable, Sendable {
    nonisolated enum Kind: String, Hashable, Sendable {
        case allergy
        case condition
        case medication
        case lifeStage
        case diet
        /// A high amount on the nutrition panel that matters for a condition.
        case nutrition
        /// An ingredient Foretaste doesn't know.
        case unrecognized
        /// The model reported an ingredient that isn't in the OCR text.
        case notOnLabel
        /// The label was hard to read.
        case lowLegibility
        /// No printed ingredient list (unlabeled food, menu, or none found).
        case noLabel
    }

    /// Stable key, used to merge duplicates ("allergy:peanut").
    var id: String
    var kind: Kind
    var level: Level
    /// Short heading, e.g. "Peanut" or "Kale + Warfarin (Coumadin)".
    var title: String
    /// One plain sentence explaining why.
    var reason: String
    /// The guideline behind the rule, when there is one.
    var source: String?
    /// Ingredient concept this is about, if any.
    var conceptID: String?
    /// The words exactly as printed on the label ("ARACHIDES").
    var printedTerms: [String]
    /// Language the printed term is in, when it was matched by alias ("fr").
    var language: String?
    /// Where on the photo to draw highlights (normalized, top-left origin).
    var boxes: [CGRect]

    /// Combines two findings with the same `id`: highest level wins and
    /// every printed term and box is kept, so nothing is lost.
    func merged(with other: Finding) -> Finding {
        var result = level >= other.level ? self : other
        result.printedTerms = Array(Set(printedTerms + other.printedTerms)).sorted()
        result.boxes = Array(Set(boxes + other.boxes))
        result.language = language ?? other.language
        return result
    }
}
