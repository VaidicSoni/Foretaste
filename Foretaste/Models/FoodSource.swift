import Foundation

/// What kind of thing was scanned. Anything without a printed ingredient
/// list can only ever be a best guess, so the engine treats it as unverified.
nonisolated enum FoodSource: String, Codable, CaseIterable, Sendable {
    case packagedLabel
    /// A package photographed without its ingredient list, usually the
    /// front. Allergens in the product name still count ("Peanut Butter
    /// Cups"), but the full list is on another side.
    case packageFront
    case unlabeledFood
    case menu

    /// True when the words came from printed packaging, so anything the
    /// model reports must be found in the OCR text.
    var isPrinted: Bool {
        self == .packagedLabel || self == .packageFront
    }
}
