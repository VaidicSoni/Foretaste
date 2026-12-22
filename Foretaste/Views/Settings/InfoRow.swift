import SwiftUI

/// An icon, a heading and a sentence, used on the About screen.
struct InfoRow: View {
    let symbol: String
    let title: String
    let text: String

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: symbol).foregroundStyle(.tint).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}
