import CoreGraphics
import Foundation

/// The photos of one food: the ingredient list (or the only photo), plus an
/// optional package front and nutrition panel.
///
/// Each photo is read on its own, so one request never has to fit three
/// photos into the on-device model's small context window.
nonisolated struct ScanPhotos: Sendable {
    var ingredients: CGImage
    var front: CGImage?
    var nutrition: CGImage?

    init(ingredients: CGImage, front: CGImage? = nil, nutrition: CGImage? = nil) {
        self.ingredients = ingredients
        self.front = front
        self.nutrition = nutrition
    }
}
