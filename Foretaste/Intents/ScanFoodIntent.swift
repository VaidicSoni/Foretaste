import AppIntents

/// "Scan food with Foretaste": opens the camera, ready to check a label for
/// everyone at the table.
struct ScanFoodIntent: AppIntent {
    static let title: LocalizedStringResource = "Scan Food"
    static let description = IntentDescription("Opens the camera to check a food for everyone at the table.")
    static var supportedModes: IntentModes { .foreground }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.open(.scan)
        return .result()
    }
}
