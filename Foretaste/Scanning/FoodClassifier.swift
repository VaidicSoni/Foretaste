import CoreGraphics
import Foundation
import Vision

/// Recognizes what kind of food is in a photo with Vision's built-in,
/// on-device image classifier — no network and no Apple Intelligence needed.
nonisolated struct FoodClassifier: Sendable {
    /// Classification identifiers, most confident first.
    @concurrent
    func classify(_ image: CGImage) async -> [String] {
        let request = ClassifyImageRequest()
        guard let observations = try? await request.perform(on: image) else { return [] }
        return observations
            .filter { $0.confidence > 0.1 }
            .sorted { $0.confidence > $1.confidence }
            .map(\.identifier)
    }
}
