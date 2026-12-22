import Foundation
import SwiftData

/// A past scan, kept on device so you can look back ("Did we check these
/// crackers?") or check the same photo again for different people.
@Model
final class ScanRecord {
    var date: Date
    var foodName: String
    /// `Level` raw value of the most serious verdict at the time.
    var overallLevelRaw: String
    /// `ScanResult.ReadMethod` raw value.
    var readMethodRaw: String
    /// The prepared photo, so it can be checked again later. Stored outside
    /// the database file because photos are large.
    @Attribute(.externalStorage) var imageData: Data?
    /// What each person got, as it was decided then.
    var verdicts: [RecordedVerdict]

    init(date: Date, foodName: String, overallLevel: Level, readMethod: ScanResult.ReadMethod,
         imageData: Data?, verdicts: [RecordedVerdict]) {
        self.date = date
        self.foodName = foodName
        self.overallLevelRaw = overallLevel.rawValue
        self.readMethodRaw = readMethod.rawValue
        self.imageData = imageData
        self.verdicts = verdicts
    }

    var overallLevel: Level { Level(rawValue: overallLevelRaw) ?? .unverified }
    var readMethod: ScanResult.ReadMethod? { ScanResult.ReadMethod(rawValue: readMethodRaw) }
}

/// One person's verdict as recorded in history.
nonisolated struct RecordedVerdict: Codable, Hashable, Sendable {
    var name: String
    var avatar: String
    var levelRaw: String
    /// The most serious reasons, as shown at the time.
    var reasons: [String]

    var level: Level { Level(rawValue: levelRaw) ?? .unverified }
}
