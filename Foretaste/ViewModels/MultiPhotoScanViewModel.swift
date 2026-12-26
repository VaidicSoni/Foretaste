import CoreGraphics
import Observation
import PhotosUI
import SwiftUI
import UIKit

/// Collects the photos for a scan in steps: package front, ingredient
/// list and nutrition panel.
@Observable
@MainActor
final class MultiPhotoScanViewModel {
    private(set) var photos: [ScanPhotoRole: CGImage] = [:]
    var errorMessage: String?

    /// The ingredient list is the one photo every check needs.
    var canCheck: Bool { photos[.ingredients] != nil }

    var scanPhotos: ScanPhotos? {
        guard let ingredients = photos[.ingredients] else { return nil }
        return ScanPhotos(ingredients: ingredients, front: photos[.front], nutrition: photos[.nutrition])
    }

    func set(_ photo: UIImage, for role: ScanPhotoRole) {
        guard let image = ImagePreparation.prepare(photo) else {
            errorMessage = "That photo couldn't be opened. Try another one."
            return
        }
        photos[role] = image
    }

    func load(_ item: PhotosPickerItem, for role: ScanPhotoRole) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let photo = UIImage(data: data)
        else {
            errorMessage = "That photo couldn't be opened. Try another one."
            return
        }
        set(photo, for: role)
    }

    func remove(_ role: ScanPhotoRole) {
        photos[role] = nil
    }
}
