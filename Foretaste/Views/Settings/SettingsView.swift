import AppIntents
import SwiftData
import SwiftUI

/// Settings, accessibility, how Foretaste decides, sources, and privacy.
struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.modelContext) private var context
    @AppStorage("hasOnboarded") private var hasOnboarded = true
    @State private var confirmsDemo = false
    @AppStorage(ScanHistoryStore.isEnabledKey) private var keepsHistory = true

    var body: some View {
        @Bindable var app = app
        NavigationStack {
            Form {
                Section {
                    Toggle("Use Apple Intelligence", isOn: $app.useAppleIntelligence)
                    LabeledContent("Status", value: statusText)
                } header: {
                    Text("Reading labels")
                } footer: {
                    Text("Apple Intelligence reads labels and writes friendlier explanations. Without it, Foretaste uses on-device text recognition. Either way, the same fixed rules decide every result.")
                }

                AppearanceSection()

                AccessibilitySection()

                Section("How Foretaste decides") {
                    InfoRow(symbol: "eye", title: "The model reads, the code decides",
                            text: "Apple Intelligence only reads the label. Every result comes from fixed rules you can see in the sources below.")
                    InfoRow(symbol: "text.magnifyingglass", title: "Checked against the photo",
                            text: "Every ingredient the model reports must also appear in the text on the photo. Anything that doesn't is flagged, not trusted.")
                    InfoRow(symbol: "questionmark.circle", title: "Unsure means Unverified",
                            text: "Blurry labels, food with no label, and unknown ingredients are marked Unverified instead of guessed.")
                    InfoRow(symbol: "exclamationmark.shield", title: "Never “safe”",
                            text: "The best result is “No listed concerns found”. Always double-check the label.")
                }

                Section("Levels") {
                    ForEach([Level.avoid, .caution, .unverified, .ok], id: \.self) { level in
                        VStack(alignment: .leading, spacing: 6) {
                            LevelBadge(level: level)
                            Text(level.guidance).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        .accessibilityElement(children: .combine)
                    }
                }

                Section {
                    ShortcutsLink()
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                } header: {
                    Text("Siri and Shortcuts")
                } footer: {
                    Text("Say “Scan food with Foretaste”, or ask Siri to check ingredients — it works on device.")
                }

                Section("Sources") {
                    NavigationLink("Guidelines behind the rules") { SourcesView() }
                }

                Section {
                    InfoRow(symbol: "lock.fill", title: "Private by design",
                            text: "No account, no network. Photos and household profiles never leave this device.")
                    Toggle("Keep scan history", isOn: $keepsHistory)
                } header: {
                    Text("Privacy")
                } footer: {
                    Text("History is stored only on this device. Guests' details are never saved.")
                }

                Section {
                    Button("Load the demo family") { confirmsDemo = true }
                    Button("Show onboarding again") { hasOnboarded = false }
                } footer: {
                    Text("Foretaste is an assistant, not medical advice. Always double-check the label.")
                        .padding(.top, 12)
                }
            }
            .themedListBackground()
            .navigationTitle("Settings")
            .onAppear { app.refreshAvailability() }
            .confirmationDialog("Replace your household with the demo family?", isPresented: $confirmsDemo, titleVisibility: .visible) {
                Button("Replace", role: .destructive) { try? app.demoHousehold.install(into: context) }
            }
        }
    }

    private var statusText: String {
        switch app.aiAvailability {
        case .available: "Ready"
        case .unavailable(let reason): reason
        }
    }
}
