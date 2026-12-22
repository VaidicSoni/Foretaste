import Foundation

/// A condition, medication or diet a person can pick on their profile.
///
/// Diets also list the concepts they exclude; conditions and medications get
/// their meaning from rules on the concepts themselves.
nonisolated struct CatalogItem: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var name: String
    var detail: String
    /// Concept ids this diet rules out (→ avoid), e.g. vegan → ["milk", "egg"].
    var excludes: [String]
    /// Reason shown when an excluded concept is found.
    var reason: String?
    /// Concept ids that might break the diet depending on their source
    /// (→ caution), e.g. gelatin for halal.
    var cautions: [String]
    /// Reason shown when a caution concept is found.
    var cautionReason: String?

    enum CodingKeys: String, CodingKey {
        case id, name, detail, excludes, reason, cautions, cautionReason
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        detail = try container.decodeIfPresent(String.self, forKey: .detail) ?? ""
        excludes = try container.decodeIfPresent([String].self, forKey: .excludes) ?? []
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        cautions = try container.decodeIfPresent([String].self, forKey: .cautions) ?? []
        cautionReason = try container.decodeIfPresent(String.self, forKey: .cautionReason)
    }
}
