import SwiftUI

/// Shown when someone's health condition depends on numbers (sodium,
/// sugar, potassium) but no nutrition panel was scanned, so a "No listed
/// concerns" isn't mistaken for "low in sodium".
struct NutritionPanelHint: View {
    let names: [String]

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text("Nutrition not checked")
                    .font(.subheadline.weight(.semibold))
                Text("An ingredient list doesn't show how much sodium, sugar or potassium a food has. For \(names.formatted(.list(type: .and))), use Scan in steps and add the nutrition facts.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: "chart.bar.doc.horizontal")
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .themedCard(cornerRadius: 24)
    }
}
