import SwiftUI

/// A searchable list of allergens to add to a person. Pushed onto the
/// editor's navigation stack (with a Back button) rather than shown as a
/// sheet: a sheet opened from a form row inside another sheet could be
/// dismissed by the system along with its parent.
struct AllergyPickerView: View {
    let existing: Set<String>
    let onPick: (String) -> Void

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private var choices: [Concept] {
        let all = app.graph.allergyChoices.filter { !existing.contains($0.id) }
        guard !search.isEmpty else { return all }
        return all.filter { $0.name.localizedStandardContains(search) }
    }

    var body: some View {
        List(choices, id: \.id) { concept in
            Button(concept.name) {
                onPick(concept.id)
                dismiss()
            }
        }
        .overlay {
            if choices.isEmpty { ContentUnavailableView.search(text: search) }
        }
        .searchable(text: $search, prompt: "Search allergens")
        .navigationTitle("Add allergy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
