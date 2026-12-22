import Foundation

/// Typical ingredients of common unlabeled foods, from `common_dishes.json`.
///
/// When there's no label and Apple Intelligence isn't available, Foretaste
/// still gives an honest best guess: "a cookie usually contains wheat, egg,
/// butter; it may contain nuts". The engine always marks this as unverified.
nonisolated struct DishCatalog: Codable, Sendable {
    nonisolated struct Dish: Codable, Hashable, Identifiable, Sendable {
        var id: String
        var name: String
        /// Words matched against Vision's image-classification labels.
        var labels: [String]
        /// Usually in this dish.
        var likely: [String]
        /// Sometimes in this dish.
        var possible: [String]
    }

    var dishes: [Dish]

    static func loadBundled(from bundle: Bundle = .main) -> DishCatalog {
        guard let url = bundle.url(forResource: "common_dishes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(DishCatalog.self, from: data)
        else { return DishCatalog(dishes: []) }
        return catalog
    }

    func dish(id: String) -> Dish? {
        dishes.first { $0.id == id }
    }

    /// The first dish whose labels match one of Vision's classifications,
    /// tried in order of Vision's confidence.
    func dish(matchingClassifications identifiers: [String]) -> Dish? {
        for identifier in identifiers {
            let label = identifier.lowercased()
            if let dish = dishes.first(where: { dish in
                dish.labels.contains { label == $0 || label.contains($0) }
            }) {
                return dish
            }
        }
        return nil
    }

    /// Turns a guessed dish into something the safety engine can check.
    func parsedFood(for dish: Dish) -> ParsedFood {
        ParsedFood(
            name: dish.name,
            source: .unlabeledFood,
            ingredients: dish.likely,
            mayContainStatement: dish.possible,
            detectedLanguage: "en",
            legibility: 1,
            reader: .rules
        )
    }
}
