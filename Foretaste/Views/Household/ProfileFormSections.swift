import SwiftUI

/// The form sections that describe one person's food needs. Shared by the
/// household editor (saved in SwiftData) and the guest editor (kept only
/// in memory), so both ask exactly the same questions.
struct ProfileFormSections: View {
    @Binding var name: String
    @Binding var avatar: String
    @Binding var lifeStage: LifeStage
    @Binding var allergies: [AllergyEntry]
    @Binding var conditions: [String]
    @Binding var medications: [String]
    @Binding var diets: [String]
    var namePrompt = "Name"

    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme

    static let avatars = ["🙂", "👧", "👦", "👩", "👨", "👵", "👴", "🤰", "👶", "🧑", "👱", "🧔", "🧒", "👩‍🦱", "👨‍🦳", "🧕"]

    var body: some View {
        Section("Name") {
            TextField(namePrompt, text: $name)
                .textContentType(.givenName)
                .submitLabel(.done)
        }

        Section("Avatar") {
            // A wrapping grid, so every choice is visible at any width.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 8)], spacing: 8) {
                ForEach(Self.avatars, id: \.self) { choice in
                    Button {
                        avatar = choice
                    } label: {
                        Text(choice)
                            .font(.largeTitle)
                            .frame(width: 52, height: 52)
                            .background(avatar == choice ? theme.accent.opacity(0.25) : .clear, in: .circle)
                            .overlay(Circle().strokeBorder(avatar == choice ? theme.accent : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Avatar \(choice)")
                    .accessibilityAddTraits(avatar == choice ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
        }

        Section {
            Picker("Life stage", selection: $lifeStage) {
                ForEach(LifeStage.allCases) { stage in
                    Text(stage.title).tag(stage)
                }
            }
        } footer: {
            Text("Infants, children, pregnancy and older age each have their own food guidelines.")
        }

        allergiesSection

        CatalogToggleSection(title: "Health conditions", items: app.graph.data.conditions, selection: $conditions)
        CatalogToggleSection(
            title: "Medicines",
            items: app.graph.data.medications,
            selection: $medications,
            footer: "Some foods change how these medicines work."
        )
        CatalogToggleSection(title: "Diets", items: app.graph.data.diets, selection: $diets)
    }

    private var allergiesSection: some View {
        Section {
            ForEach($allergies, id: \.conceptID) { $entry in
                Picker(selection: $entry.severity) {
                    ForEach(Severity.allCases) { severity in
                        Text(severity.title).tag(severity)
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.graph.concept(entry.conceptID)?.name ?? entry.conceptID)
                        Text(entry.severity.detail).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { allergies.remove(atOffsets: $0) }

            NavigationLink {
                AllergyPickerView(existing: Set(allergies.map(\.conceptID))) { conceptID in
                    allergies.append(AllergyEntry(conceptID: conceptID, severity: .avoid))
                }
            } label: {
                Label("Add allergy", systemImage: "plus.circle")
            }
        } header: {
            Text("Allergies and foods to avoid")
        } footer: {
            Text("“Severe” also flags foods that only “may contain” it.")
        }
    }
}
