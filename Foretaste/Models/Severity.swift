import Foundation

/// How strongly a person reacts to an allergen.
///
/// Severity decides how "may contain" warnings are treated: for a severe
/// allergy, cross-contact is a real risk, so it escalates to `avoid`.
nonisolated enum Severity: String, Codable, CaseIterable, Identifiable, Sendable {
    case severe
    case avoid
    case prefer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .severe: "Severe"
        case .avoid: "Avoid"
        case .prefer: "Prefer not"
        }
    }

    var detail: String {
        switch self {
        case .severe: "Even traces are dangerous"
        case .avoid: "Must not eat it"
        case .prefer: "Would rather not eat it"
        }
    }
}
