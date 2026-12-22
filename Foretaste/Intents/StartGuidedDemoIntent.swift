import AppIntents

/// Opens the two-minute guided demo.
struct StartGuidedDemoIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Guided Demo"
    static let description = IntentDescription("Shows how Foretaste checks food for a family, using sample labels.")
    static var supportedModes: IntentModes { .foreground }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.open(.guidedDemo)
        return .result()
    }
}
