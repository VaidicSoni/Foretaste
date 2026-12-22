import Foundation
import FoundationModels

/// Turns the engine's verdict into one or two friendly sentences per person.
///
/// The model is handed the verdict and its reasons and asked only to say
/// them plainly — it never decides anything. If it's unavailable, or its
/// wording drifts (calls food "safe", or contradicts the level), Foretaste
/// uses a template sentence built from the same facts.
nonisolated struct ExplanationService: Sendable {
    @Generable
    nonisolated struct Explanation {
        @Guide(description: "One or two short, kind sentences for a family member. Plain words, no jargon.")
        var text: String
    }

    private static let instructions = """
        You explain food label results to a family. You are given a person's \
        result and the reasons, decided by a separate safety system. Restate \
        them in one or two short, plain sentences. Do not change the result, \
        do not add new facts or medical advice, and never call food "safe".
        """

    @concurrent
    func explain(_ verdict: PersonVerdict, foodName: String, useAI: Bool) async -> String {
        let fallback = Self.template(for: verdict, foodName: foodName)
        guard useAI, AIAvailability.current.isAvailable, verdict.level != .ok else { return fallback }

        let reasons = verdict.findings.prefix(4).map { "- \($0.title): \($0.reason)" }.joined(separator: "\n")
        do {
            let session = LanguageModelSession(instructions: Self.instructions)
            let response = try await session.respond(
                generating: Explanation.self,
                options: GenerationOptions(samplingMode: .greedy)
            ) {
                "Person: \(verdict.person.name)"
                "Food: \(foodName)"
                "Result: \(verdict.headline)"
                "Reasons:\n\(reasons)"
            }
            let text = response.content.text.trimmingCharacters(in: .whitespacesAndNewlines)
            return Self.isFaithful(text, to: verdict) ? text : fallback
        } catch {
            return fallback
        }
    }

    /// Rejects wording that could mislead: claims of safety, or an avoid
    /// result that doesn't mention avoiding.
    static func isFaithful(_ text: String, to verdict: PersonVerdict) -> Bool {
        let lower = text.lowercased()
        guard !text.isEmpty, text.count < 400 else { return false }
        if lower.contains("safe") || lower.contains("no risk") || lower.contains("fine to eat") { return false }
        if verdict.level == .avoid && !(lower.contains("avoid") || lower.contains("not eat") || lower.contains("shouldn't eat")) {
            return false
        }
        return true
    }

    /// Plain template wording, built only from the engine's findings.
    static func template(for verdict: PersonVerdict, foodName: String) -> String {
        let name = verdict.person.name
        switch verdict.level {
        case .ok:
            return "No listed concerns found for \(name). Always double-check the label."
        case .avoid:
            let reason = verdict.findings.first { $0.level == .avoid }?.reason ?? ""
            return "\(name) should avoid this. \(reason)"
        case .caution:
            let reason = verdict.findings.first { $0.level == .caution }?.reason ?? ""
            return "Caution for \(name). \(reason)"
        case .unverified:
            let reason = verdict.findings.first?.reason ?? "Foretaste couldn't verify this food."
            return "Couldn't verify this for \(name). \(reason)"
        }
    }
}
