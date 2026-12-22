import SwiftUI

/// Adds or edits a temporary guest (or a quick-check profile). Nothing here
/// is saved to disk.
struct GuestEditorView: View {
    enum Purpose {
        case guest
        case quickCheck

        var title: String {
            switch self {
            case .guest: "Guest"
            case .quickCheck: "Quick check"
            }
        }
    }

    let purpose: Purpose
    let onSave: (PersonProfile) -> Void

    @State private var profile: PersonProfile
    @Environment(\.dismiss) private var dismiss

    init(purpose: Purpose, profile: PersonProfile? = nil, onSave: @escaping (PersonProfile) -> Void) {
        self.purpose = purpose
        self.onSave = onSave
        // Start with an empty name so the prompt shows; Save fills in a
        // default if it's left blank.
        _profile = State(initialValue: profile ?? PersonProfile(name: "", avatar: "🧑"))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label {
                        Text(purpose == .quickCheck
                             ? "Check food for someone who isn't in your household. Only this profile is checked, and it isn't saved."
                             : "Guests are checked alongside your household for this meal. Their details stay in memory only and are never saved.")
                    } icon: {
                        Image(systemName: "lock.shield").foregroundStyle(.tint)
                    }
                    .font(.footnote)
                } footer: {
                    // Shown at the top, next to the disabled Save, so the
                    // reason is visible without scrolling.
                    if !hasNeeds {
                        Label("Add at least one allergy, health condition, medicine or diet to continue.", systemImage: "info.circle")
                            .font(.subheadline)
                    }
                }

                ProfileFormSections(
                    name: $profile.name,
                    avatar: $profile.avatar,
                    lifeStage: $profile.lifeStage,
                    allergies: $profile.allergies,
                    conditions: $profile.conditions,
                    medications: $profile.medications,
                    diets: $profile.diets,
                    namePrompt: purpose == .quickCheck ? "Who is it for? (optional)" : "Guest's name (optional)"
                )

            }
            .navigationTitle(purpose.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(purpose == .quickCheck ? "Start" : "Save", role: .confirm) {
                        var saved = profile
                        if saved.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            saved.name = purpose == .quickCheck ? "Someone else" : "Guest"
                        }
                        onSave(saved)
                        dismiss()
                    }
                    .disabled(!hasNeeds)
                }
            }
        }
    }

    /// A guest with nothing to check would always get "No listed concerns",
    /// which could be misread as a clean bill of health.
    private var hasNeeds: Bool { profile.hasDietaryNeeds }
}
