import Foundation

/// How much concern a food raises for one person.
///
/// Ordered from least to most concerning so the safety engine can take the
/// `max` of all findings: a single `avoid` always wins over any number of `ok`s.
nonisolated enum Level: String, Codable, CaseIterable, Comparable, Sendable {
    case ok
    case unverified
    case caution
    case avoid

    /// Explicit rank instead of declaration order, so reordering cases can
    /// never silently change safety decisions.
    private var rank: Int {
        switch self {
        case .ok: 0
        case .unverified: 1
        case .caution: 2
        case .avoid: 3
        }
    }

    static func < (lhs: Level, rhs: Level) -> Bool {
        lhs.rank < rhs.rank
    }

    /// User-facing word. The app never says "safe" — the best result is
    /// "No listed concerns".
    var title: String {
        switch self {
        case .ok: "No listed concerns"
        case .unverified: "Unverified"
        case .caution: "Caution"
        case .avoid: "Avoid"
        }
    }

    /// SF Symbol shown next to the title so the verdict never relies on colour alone.
    var symbolName: String {
        switch self {
        case .ok: "checkmark.circle"
        case .unverified: "questionmark.circle"
        case .caution: "exclamationmark.triangle"
        case .avoid: "xmark.octagon"
        }
    }
}
