import Foundation

/// What one photo in a multi-photo scan shows.
nonisolated enum ScanPhotoRole: String, CaseIterable, Identifiable, Hashable, Sendable {
    case front
    case ingredients
    case nutrition

    var id: String { rawValue }

    var title: String {
        switch self {
        case .front: "Front of the package"
        case .ingredients: "Ingredient list"
        case .nutrition: "Nutrition facts"
        }
    }

    var detail: String {
        switch self {
        case .front: "Optional. Gives the product its name."
        case .ingredients: "Needed. Every ingredient is checked for each person."
        case .nutrition: "Optional. Checks sodium, sugar and potassium for health conditions."
        }
    }

    var symbolName: String {
        switch self {
        case .front: "shippingbox"
        case .ingredients: "list.bullet.rectangle"
        case .nutrition: "chart.bar.doc.horizontal"
        }
    }

    var isRequired: Bool { self == .ingredients }
}
