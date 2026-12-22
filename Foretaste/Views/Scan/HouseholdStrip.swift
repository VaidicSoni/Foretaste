import SwiftUI

/// "Checking for: 👧 Maya · 👨 Dad" — one chip per person.
struct HouseholdStrip: View {
    let people: [PersonProfile]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(people) { person in
                    HStack(spacing: 6) {
                        Text(person.avatar).accessibilityHidden(true)
                        Text(person.name).font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(.regularMaterial, in: .capsule)
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Checking for " + people.map(\.name).formatted(.list(type: .and)))
    }
}
