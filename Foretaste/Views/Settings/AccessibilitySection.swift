import SwiftUI

/// Options that make results easier to take in, on top of the system
/// settings (VoiceOver, Dynamic Type, Increase Contrast, Reduce Motion)
/// which Foretaste follows automatically.
struct AccessibilitySection: View {
    @AppStorage(AccessibilityPreferences.simpleResultsKey) private var simpleResults = false
    @AppStorage(AccessibilityPreferences.autoReadKey) private var autoRead = false
    @AppStorage(AccessibilityPreferences.hapticsKey) private var haptics = true

    var body: some View {
        Section {
            Toggle(isOn: $simpleResults) {
                Label("Simple results", systemImage: "textformat.size.larger")
            }
            Toggle(isOn: $autoRead) {
                Label("Read results aloud", systemImage: "speaker.wave.2")
            }
            Toggle(isOn: $haptics) {
                Label("Result haptics", systemImage: "hand.tap")
            }
        } header: {
            Text("Accessibility")
        } footer: {
            Text("Simple results show each person's answer in large type with one clear instruction. Haptics tap once for no listed concerns, twice for caution, and three times for avoid. Foretaste also follows VoiceOver, Larger Text, Bold Text, Increase Contrast, Reduce Motion and Reduce Transparency.")
        }
    }
}
