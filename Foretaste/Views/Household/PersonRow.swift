import SwiftUI

/// A household member with a one-line summary of what Foretaste checks.
struct PersonRow: View {
    let person: Person
    let graph: IngredientGraph

    var body: some View {
        HStack(spacing: 14) {
            Text(person.avatar)
                .font(.largeTitle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(person.name.isEmpty ? "Unnamed" : person.name)
                    .font(.headline)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Edit")
    }

    private var summary: String { person.profile.needsSummary(graph: graph) }
}
