import SwiftUI

/// Type or paste an ingredient list instead of taking a photo: for Macs and
/// iPads without a camera, labels too shiny or curved to photograph, or a
/// list copied from a shop's website.
struct TypeIngredientsView: View {
    let onCheck: (_ text: String, _ name: String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var text = ""
    @FocusState private var focusesIngredients: Bool

    private var canCheck: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Ingredients", text: $text, prompt: Text("Wheat flour, sugar, peanuts…"), axis: .vertical)
                        .lineLimit(5...12)
                        .focused($focusesIngredients)
                        .accessibilityHint("Type or paste the full ingredient list, including any Contains or May contain lines.")
                    // PasteButton reads the clipboard only when tapped, so
                    // there's no "allow paste" prompt.
                    PasteButton(payloadType: String.self) { strings in
                        guard let pasted = strings.first else { return }
                        text = text.isEmpty ? pasted : text + "\n" + pasted
                    }
                    .buttonBorderShape(.capsule)
                } header: {
                    Text("Ingredients")
                } footer: {
                    Text("Include any “Contains” or “May contain” lines — they matter for severe allergies.")
                }

                Section("Food name (optional)") {
                    TextField("Food name", text: $name, prompt: Text("e.g. Granola bar"))
                        .submitLabel(.done)
                }
            }
            .navigationTitle("Type ingredients")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Check", role: .confirm) {
                        onCheck(text, name)
                        dismiss()
                    }
                    .disabled(!canCheck)
                }
            }
            .onAppear { focusesIngredients = true }
        }
    }
}

#Preview {
    TypeIngredientsView { _, _ in }
}
