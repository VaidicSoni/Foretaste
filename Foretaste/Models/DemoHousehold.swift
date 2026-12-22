import Foundation
import SwiftData

/// The ready-made Rivera family from `demo_household.json`, so a judge can
/// try Foretaste in seconds without setting anything up.
nonisolated struct DemoHousehold: Codable, Sendable {
    var familyName: String
    var people: [PersonProfile]

    enum LoadError: Error {
        case missingResource
    }

    static func loadBundled(from bundle: Bundle = .main) throws -> DemoHousehold {
        guard let url = bundle.url(forResource: "demo_household", withExtension: "json") else {
            throw LoadError.missingResource
        }
        return try JSONDecoder().decode(DemoHousehold.self, from: Data(contentsOf: url))
    }
}

extension DemoHousehold {
    /// Replaces everyone in the store with the demo family.
    @MainActor
    func install(into context: ModelContext) throws {
        try context.delete(model: Person.self)
        for (index, profile) in people.enumerated() {
            context.insert(Person(
                name: profile.name,
                avatar: profile.avatar,
                lifeStage: profile.lifeStage,
                allergies: profile.allergies,
                conditions: profile.conditions,
                medications: profile.medications,
                diets: profile.diets,
                sortIndex: index
            ))
        }
        try context.save()
    }
}
