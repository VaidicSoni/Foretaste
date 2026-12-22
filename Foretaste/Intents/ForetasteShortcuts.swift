import AppIntents

/// Shortcuts that work as soon as the app is installed: in Siri, Spotlight,
/// the Shortcuts app and on the Action button.
struct ForetasteShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ScanFoodIntent(),
            phrases: [
                "Scan food with \(.applicationName)",
                "Check a food label with \(.applicationName)",
                "Can we eat this with \(.applicationName)",
            ],
            shortTitle: "Scan Food",
            systemImageName: "camera.viewfinder"
        )
        AppShortcut(
            intent: CheckIngredientsIntent(),
            phrases: ["Check ingredients with \(.applicationName)"],
            shortTitle: "Check Ingredients",
            systemImageName: "text.magnifyingglass"
        )
        AppShortcut(
            intent: ChooseWhosEatingIntent(),
            phrases: [
                "Who's eating in \(.applicationName)",
                "Add a guest in \(.applicationName)",
            ],
            shortTitle: "Who's Eating",
            systemImageName: "person.2.badge.plus"
        )
        AppShortcut(
            intent: StartGuidedDemoIntent(),
            phrases: ["Show the \(.applicationName) demo"],
            shortTitle: "Guided Demo",
            systemImageName: "play.circle"
        )
    }
}
