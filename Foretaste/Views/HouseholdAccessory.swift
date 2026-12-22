import SwiftUI

/// The tab bar accessory on the Scan tab: who the next scan is for, one tap
/// from changing it. Shrinks to avatars only when the tab bar is minimized.
struct HouseholdAccessory: View {
    let people: [PersonProfile]
    let summary: String
    let onEdit: () -> Void

    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        Button(action: onEdit) {
            HStack(spacing: 8) {
                Text(people.prefix(5).map(\.avatar).joined())
                    .accessibilityHidden(true)
                if placement == .inline {
                    Text(summary)
                        .font(.footnote.weight(.medium))
                        .lineLimit(1)
                } else {
                    Text("Checking for \(summary)")
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: "person.2.badge.gearshape")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Checking for \(summary)")
        .accessibilityHint("Choose who's eating")
        .accessibilityInputLabels(["Who's eating", "Checking for"])
    }
}
