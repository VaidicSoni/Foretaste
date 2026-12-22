import Foundation

/// Everything the engine concluded about one scan.
nonisolated struct SafetyAssessment: Hashable, Sendable {
    var food: ParsedFood
    /// One verdict per person, in household order.
    var verdicts: [PersonVerdict]
    /// Every piece of the label and what it was recognized as.
    var items: [LabelItem]
    /// Problems with the scan itself (hard to read, no label…) that apply to everyone.
    var notices: [Finding]

    /// The most serious level across the whole household.
    var overallLevel: Level {
        verdicts.map(\.level).max() ?? .ok
    }

    /// Most serious first, ties in household order, so the person at risk
    /// is seen (and read by VoiceOver) before everyone else.
    var verdictsBySeverity: [PersonVerdict] {
        verdicts.enumerated()
            .sorted { lhs, rhs in
                lhs.element.level != rhs.element.level
                    ? lhs.element.level > rhs.element.level
                    : lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    var unrecognizedItems: [LabelItem] {
        items.filter { !$0.isRecognized }
    }
}
