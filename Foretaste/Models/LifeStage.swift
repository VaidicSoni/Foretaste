import Foundation

/// A person's life stage. Some ingredients only matter at certain stages
/// (honey for infants, alcohol during pregnancy).
nonisolated enum LifeStage: String, Codable, CaseIterable, Identifiable, Sendable {
    case infant
    case child
    case adult
    case pregnant
    case olderAdult

    var id: String { rawValue }

    var title: String {
        switch self {
        case .infant: "Infant (under 1)"
        case .child: "Child"
        case .adult: "Adult"
        case .pregnant: "Pregnant"
        case .olderAdult: "Older adult"
        }
    }
}
