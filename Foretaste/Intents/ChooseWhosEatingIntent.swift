import AppIntents

/// Opens "Who's eating?" to pick people, add guests, or start a quick check.
struct ChooseWhosEatingIntent: AppIntent {
    static let title: LocalizedStringResource = "Choose Who's Eating"
    static let description = IntentDescription("Choose household members for this meal, add guests, or check for someone else.")
    static var supportedModes: IntentModes { .foreground }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.open(.chooseWhosEating)
        return .result()
    }
}
