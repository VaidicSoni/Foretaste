import Foundation

/// One allergy on a person's profile: which ingredient concept, and how severe.
nonisolated struct AllergyEntry: Codable, Hashable, Sendable {
    /// Concept id from the ingredient graph, e.g. "peanut" or "milk".
    var conceptID: String
    var severity: Severity
}
