import Foundation
@testable import Foretaste

/// Shared fixtures for the test suites.
enum TestSupport {
    /// The real bundled graph, loaded once. Tests run against the same data
    /// the app ships, so a bad JSON edit fails a test instead of a demo.
    static let graph: IngredientGraph = {
        do {
            return try IngredientGraph.loadBundled(from: Bundle(for: Person.self))
        } catch {
            fatalError("Could not load ingredient_graph.json: \(error)")
        }
    }()

    /// Concept ids found in `text`, in reading order.
    static func conceptIDs(in text: String) -> [String] {
        graph.matches(in: text).map(\.conceptID)
    }
}
