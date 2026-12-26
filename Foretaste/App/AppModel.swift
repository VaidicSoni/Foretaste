import CoreGraphics
import Foundation
import Observation

/// App-wide services and settings, shared through the SwiftUI environment.
@Observable
@MainActor
final class AppModel {
    let graph: IngredientGraph
    let dishes: DishCatalog
    let pipeline: ScanPipeline
    let demoHousehold: DemoHousehold
    let speech = SpeechService()
    /// Who's eating right now: household members plus any guests.
    let table = TableSession()

    /// Settings toggle. Off forces the on-device text-recognition path, which
    /// is also how a judge can see the app work without Apple Intelligence.
    var useAppleIntelligence: Bool {
        didSet { UserDefaults.standard.set(useAppleIntelligence, forKey: Self.useAIKey) }
    }

    private(set) var aiAvailability = AIAvailability.current

    /// Apple Intelligence is both allowed by the user and ready on the device.
    var isAIActive: Bool { useAppleIntelligence && aiAvailability.isAvailable }

    private static let useAIKey = "useAppleIntelligence"

    init() {
        // The bundled JSON is part of the app and covered by unit tests, so
        // failing to load it is a build problem, not a runtime condition.
        do {
            graph = try IngredientGraph.loadBundled()
            demoHousehold = try DemoHousehold.loadBundled()
        } catch {
            fatalError("Bundled data failed to load: \(error)")
        }
        dishes = DishCatalog.loadBundled()
        pipeline = ScanPipeline(graph: graph, dishes: dishes)
        useAppleIntelligence = UserDefaults.standard.object(forKey: Self.useAIKey) as? Bool ?? true
    }

    func refreshAvailability() {
        aiAvailability = AIAvailability.current
    }

    /// Runs one scan for the given people.
    func scan(
        _ image: CGImage,
        for people: [PersonProfile],
        dishHint: String? = nil,
        allowAI: Bool = true
    ) async -> ScanResult {
        await pipeline.scan(image, people: people, useAI: allowAI && isAIActive, dishHint: dishHint)
    }

    /// Runs a scan in steps (ingredients plus optional front and nutrition photos).
    func scan(_ photos: ScanPhotos, for people: [PersonProfile], allowAI: Bool = true) async -> ScanResult {
        await pipeline.scan(photos, people: people, useAI: allowAI && isAIActive)
    }
}
