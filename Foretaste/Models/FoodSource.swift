import Foundation

/// What kind of thing was scanned. Anything without a printed ingredient
/// list can only ever be a best guess, so the engine treats it as unverified.
nonisolated enum FoodSource: String, Codable, CaseIterable, Sendable {
    case packagedLabel
    case unlabeledFood
    case menu
}
