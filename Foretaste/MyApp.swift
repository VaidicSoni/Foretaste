import SwiftData
import SwiftUI
import TipKit

@main
struct ForetasteApp: App {
    @State private var app = AppModel()

    init() {
        // Tips are stored on device only (no CloudKit sync).
        try? Tips.configure([.displayFrequency(.immediate)])
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
        }
        // Household profiles stay on device only; no CloudKit, no accounts.
        .modelContainer(for: [Person.self, ScanRecord.self])

        // A streamlined UI when Assistive Access is on (iOS/iPadOS only;
        // unused on Mac). Same data and engine, far fewer choices.
        AssistiveAccess {
            AssistiveAccessRootView()
                .environment(app)
                .modelContainer(for: [Person.self, ScanRecord.self])
        }
    }
}
