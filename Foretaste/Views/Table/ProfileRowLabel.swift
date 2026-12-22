import SwiftUI

/// Avatar, name and a one-line summary of what's checked for a person.
struct ProfileRowLabel: View {
    let profile: PersonProfile
    let graph: IngredientGraph
    var badge: String?

    var body: some View {
        HStack(spacing: 12) {
            Text(profile.avatar)
                .font(.title)
                .frame(width: 44, height: 44)
                .background(.tint.opacity(0.12), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(profile.name).font(.headline)
                    if let badge {
                        Text(badge)
                            .font(.footnote.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.tint.opacity(0.15), in: .capsule)
                    }
                }
                Text(profile.needsSummary(graph: graph))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
