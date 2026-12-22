import SwiftData
import UIKit

/// Saves finished scans to history.
@MainActor
enum ScanHistoryStore {
    static let isEnabledKey = "keepScanHistory"

    /// History is on unless turned off in Settings.
    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: isEnabledKey) as? Bool ?? true
    }

    static func save(_ result: ScanResult, in context: ModelContext) {
        guard isEnabled else { return }
        let assessment = result.assessment
        // A smaller copy is plenty to check again and keeps storage modest.
        let data = ImagePreparation.prepare(UIImage(cgImage: result.image), maxDimension: 1600)
            .flatMap { UIImage(cgImage: $0).jpegData(compressionQuality: 0.75) }
        let record = ScanRecord(
            date: result.date,
            foodName: assessment.food.name.isEmpty ? "Unnamed food" : assessment.food.name,
            overallLevel: assessment.overallLevel,
            readMethod: result.readMethod,
            imageData: data,
            verdicts: assessment.verdictsBySeverity.map { verdict in
                RecordedVerdict(
                    name: verdict.person.name,
                    avatar: verdict.person.avatar,
                    levelRaw: verdict.level.rawValue,
                    reasons: verdict.findings.prefix(3).map(\.title)
                )
            }
        )
        context.insert(record)
        try? context.save()
    }
}
