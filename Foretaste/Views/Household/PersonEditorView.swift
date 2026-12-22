import SwiftData
import SwiftUI

/// Edits one saved household member.
struct PersonEditorView: View {
    @Bindable var person: Person

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            ProfileFormSections(
                name: $person.name,
                avatar: $person.avatar,
                lifeStage: $person.lifeStage,
                allergies: $person.allergies,
                conditions: $person.conditions,
                medications: $person.medications,
                diets: $person.diets
            )
        }
        .navigationTitle(person.name.isEmpty ? "New person" : person.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .onDisappear {
            // A person added then left without a name is cleaned up rather
            // than leaving an "Unnamed" row behind.
            if person.name.trimmingCharacters(in: .whitespaces).isEmpty
                && person.allergies.isEmpty && person.conditions.isEmpty
                && person.medications.isEmpty && person.diets.isEmpty {
                context.delete(person)
            }
        }
    }
}
