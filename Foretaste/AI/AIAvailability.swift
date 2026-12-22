import Foundation
import FoundationModels

/// Whether Apple Intelligence can be used right now, and why not if it can't.
nonisolated enum AIAvailability: Equatable, Sendable {
    case available
    case unavailable(reason: String)

    static var current: AIAvailability {
        switch SystemLanguageModel.default.availability {
        case .available:
            return .available
        case .unavailable(.deviceNotEligible):
            return .unavailable(reason: "This device doesn't support Apple Intelligence.")
        case .unavailable(.appleIntelligenceNotEnabled):
            return .unavailable(reason: "Apple Intelligence is turned off in Settings.")
        case .unavailable(.modelNotReady):
            return .unavailable(reason: "Apple Intelligence is still getting ready.")
        case .unavailable:
            return .unavailable(reason: "Apple Intelligence isn't available right now.")
        }
    }

    var isAvailable: Bool { self == .available }
}
