import CoreGraphics
import Foundation
import Observation

/// Drives the result screen: holds the scan and fills in each person's
/// plain-language explanation (template immediately, model wording later).
@Observable
@MainActor
final class ResultViewModel {
    let result: ScanResult
    private let useAI: Bool

    /// Person id → sentence shown on their card.
    private(set) var explanations: [String: String] = [:]

    init(result: ScanResult, useAI: Bool) {
        self.result = result
        self.useAI = useAI
        // Templates first so the card is never empty while the model works.
        for verdict in result.assessment.verdicts {
            explanations[verdict.id] = ExplanationService.template(for: verdict, foodName: foodName)
        }
    }

    var assessment: SafetyAssessment { result.assessment }

    var foodName: String {
        let name = assessment.food.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "This food" : name
    }

    var orderedVerdicts: [PersonVerdict] { assessment.verdictsBySeverity }

    /// One summary line, e.g. "Avoid for Maya. No listed concerns for Dad."
    var summary: String {
        orderedVerdicts.map { "\($0.level.title) for \($0.person.name)." }.joined(separator: " ")
    }

    /// One box per printed word that mattered to someone, coloured by the
    /// most serious level any person got for it.
    var highlights: [HighlightedImageView.Highlight] {
        var best: [CGRect: (Level, String)] = [:]
        for verdict in assessment.verdicts {
            for finding in verdict.findings where finding.level > .ok {
                for box in finding.boxes {
                    if let existing = best[box], existing.0 >= finding.level { continue }
                    best[box] = (finding.level, "\(finding.title), \(finding.level.title)")
                }
            }
        }
        return best.map { box, value in
            HighlightedImageView.Highlight(
                id: "\(box.minX)-\(box.minY)-\(box.width)",
                box: box,
                level: value.0,
                label: value.1
            )
        }
        .sorted { $0.level < $1.level }
    }

    /// Lines read aloud by the speaker button.
    var spokenLines: [String] {
        [foodName + "."] + orderedVerdicts.map { explanations[$0.id] ?? $0.headline }
            + ["Always double-check the label."]
    }

    /// Plain text for the share sheet, e.g. to tell a guest's parent what's
    /// in a snack. Lists each person's level and reasons, and keeps the
    /// "double-check" reminder so a shared answer never reads as "safe".
    var shareText: String {
        var lines = ["\(foodName) — checked with Foretaste", ""]
        for verdict in orderedVerdicts {
            lines.append("\(verdict.person.name): \(verdict.level.title)")
            for finding in verdict.findings where finding.level > .ok {
                lines.append("  • \(finding.title): \(finding.reason)")
            }
        }
        lines += ["", "Always double-check the label."]
        return lines.joined(separator: "\n")
    }

    /// Lines read aloud for one person (VoiceOver custom action).
    func spokenLines(for verdict: PersonVerdict) -> [String] {
        ["\(verdict.person.name): \(verdict.level.title).", explanations[verdict.id] ?? verdict.headline]
    }

    func loadExplanations() async {
        guard useAI else { return }
        let food = foodName
        await withTaskGroup(of: (String, String).self) { group in
            for verdict in assessment.verdicts where verdict.level != .ok {
                group.addTask {
                    let text = await ExplanationService().explain(verdict, foodName: food, useAI: true)
                    return (verdict.id, text)
                }
            }
            for await (id, text) in group {
                explanations[id] = text
            }
        }
    }
}
