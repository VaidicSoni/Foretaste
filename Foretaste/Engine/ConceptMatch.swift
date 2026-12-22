import Foundation

/// One place where a known ingredient concept was found in a piece of text.
nonisolated struct ConceptMatch: Hashable, Sendable {
    var conceptID: String
    /// The normalized alias that matched, e.g. "arachide".
    var alias: String
    /// Language of the alias that matched ("fr"), used to show translations.
    var language: String
    /// Position of the match inside the normalized text, for ordering.
    var offset: Int
}
