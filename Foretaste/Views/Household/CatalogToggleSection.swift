import SwiftUI

/// A form section of on/off switches for conditions, medicines or diets.
struct CatalogToggleSection: View {
    let title: String
    let items: [CatalogItem]
    @Binding var selection: [String]
    var footer: String?

    var body: some View {
        Section {
            ForEach(items, id: \.id) { item in
                Toggle(isOn: binding(for: item.id)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name)
                        Text(item.detail).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text(title)
        } footer: {
            if let footer { Text(footer) }
        }
    }

    private func binding(for id: String) -> Binding<Bool> {
        Binding(
            get: { selection.contains(id) },
            set: { isOn in
                if isOn {
                    if !selection.contains(id) { selection.append(id) }
                } else {
                    selection.removeAll { $0 == id }
                }
            }
        )
    }
}
