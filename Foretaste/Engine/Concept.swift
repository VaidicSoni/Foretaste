import Foundation

/// One ingredient idea in the graph, with every name it appears under on labels.
///
/// "whey", "lactosérum" and "Molke" are all aliases of the same concept, and
/// that concept's `parents` (["milk"]) carry the allergy meaning up the graph.
nonisolated struct Concept: Codable, Hashable, Identifiable, Sendable {
    nonisolated enum Kind: String, Codable, Sendable {
        /// A major allergen people list on their profile (peanut, milk…).
        case allergen
        /// Something made from an allergen (whey → milk).
        case derivative
        /// A grouping concept (gluten, tree nuts, added sugar).
        case group
        /// A whole food with medical relevance (kale, grapefruit).
        case food
        /// A food additive (aspartame, phosphates).
        case additive
        /// An everyday ingredient with no known concerns (water, salt).
        /// Listed so it is recognized rather than reported as unknown.
        case common
    }

    var id: String
    /// Human-readable English name, e.g. "Peanut".
    var name: String
    var kind: Kind
    /// Label names keyed by BCP-47 language code ("en", "fr", "ja"…).
    var aliases: [String: [String]]
    var parents: [String]
    var interactions: [MedicationRule]
    var conditions: [ConditionRule]
    var lifeStages: [LifeStageRule]
    var notes: String?
    var source: String?

    enum CodingKeys: String, CodingKey {
        case id, name, kind, aliases, parents, interactions, conditions, lifeStages, notes, source
    }

    // Most fields are optional in the JSON so the file stays readable.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? id.capitalized
        kind = try container.decode(Kind.self, forKey: .kind)
        aliases = try container.decodeIfPresent([String: [String]].self, forKey: .aliases) ?? [:]
        parents = try container.decodeIfPresent([String].self, forKey: .parents) ?? []
        interactions = try container.decodeIfPresent([MedicationRule].self, forKey: .interactions) ?? []
        conditions = try container.decodeIfPresent([ConditionRule].self, forKey: .conditions) ?? []
        lifeStages = try container.decodeIfPresent([LifeStageRule].self, forKey: .lifeStages) ?? []
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        source = try container.decodeIfPresent(String.self, forKey: .source)
    }
}
