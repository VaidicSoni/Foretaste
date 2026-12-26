import CoreGraphics
import Foundation
import Observation
import PhotosUI
import SwiftUI
import UIKit

/// Runs scans from the camera, the photo library or a sample, and holds
/// the result to show.
@Observable
@MainActor
final class ScanViewModel {
    private(set) var isScanning = false
    /// The photo being read, shown under the scanning beam.
    private(set) var scanningImage: CGImage?
    /// Setting this pushes the result screen.
    var result: ScanResult?
    /// Whether Apple Intelligence was allowed for the current result, so
    /// explanations follow the same choice.
    private(set) var resultUsedAI = false
    var errorMessage: String?

    func scan(
        _ image: CGImage,
        people: [PersonProfile],
        app: AppModel,
        dishHint: String? = nil,
        allowAI: Bool = true
    ) async {
        guard !isScanning else { return }
        isScanning = true
        scanningImage = image
        defer {
            isScanning = false
            scanningImage = nil
        }
        let scanned = await app.scan(image, for: people, dishHint: dishHint, allowAI: allowAI)
        resultUsedAI = allowAI && app.isAIActive
        result = scanned
    }

    /// A scan in steps: ingredient list plus optional front and nutrition photos.
    func scan(photos: ScanPhotos, people: [PersonProfile], app: AppModel) async {
        guard !isScanning else { return }
        isScanning = true
        scanningImage = photos.ingredients
        defer {
            isScanning = false
            scanningImage = nil
        }
        let scanned = await app.scan(photos, for: people)
        resultUsedAI = app.isAIActive
        result = scanned
    }

    func scan(photo: UIImage, people: [PersonProfile], app: AppModel) async {
        guard let image = ImagePreparation.prepare(photo) else {
            errorMessage = "That photo couldn't be opened. Try another one."
            return
        }
        await scan(image, people: people, app: app)
    }

    func scan(item: PhotosPickerItem, people: [PersonProfile], app: AppModel) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let photo = UIImage(data: data)
            else {
                errorMessage = "That photo couldn't be opened. Try another one."
                return
            }
            await scan(photo: photo, people: people, app: app)
        } catch {
            errorMessage = "That photo couldn't be opened. Try another one."
        }
    }

    /// Checks typed or pasted ingredients. The text is drawn as a plain
    /// label card so the result screen looks the same as for a photo.
    func check(typed text: String, name: String, people: [PersonProfile], app: AppModel) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let card = DemoLabelArt(
            brand: "Typed in Foretaste",
            product: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Ingredients" : name,
            flavor: "",
            bodyLines: [trimmed],
            footer: "",
            tint: Color(red: 0.3, green: 0.33, blue: 0.38)
        )
        let renderer = ImageRenderer(content: DemoSampleArtView(art: .label(card)))
        renderer.scale = 2
        guard let image = renderer.cgImage else {
            errorMessage = "Those ingredients couldn't be checked. Try again."
            return
        }
        // No model is involved, so explanations use the plain templates.
        resultUsedAI = false
        result = app.pipeline.check(typed: trimmed, name: name, people: people, image: image)
    }

    func scan(sample: DemoSample, people: [PersonProfile], app: AppModel) async {
        if sample.nutritionArt != nil, let photos = sample.renderPhotos() {
            await scan(photos: photos, people: people, app: app)
            return
        }
        guard let image = sample.renderImage() else {
            errorMessage = "The sample couldn't be drawn."
            return
        }
        await scan(image, people: people, app: app, dishHint: sample.dishHint)
    }
}
