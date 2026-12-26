import SwiftUI

/// A bundled sample, shown as a thumbnail of its label.
struct SampleTile: View {
    let sample: DemoSample

    /// Rendered once per tile; the art is drawn in SwiftUI, not loaded.
    @State private var thumbnail: CGImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // A fixed cell the thumbnail fills, so a wide label image can't
            // push the tile wider than its grid column.
            Rectangle()
                .fill(.quaternary)
                .frame(height: 110)
                // Anchored top-leading, where a label's brand and product
                // name are printed; the overflow is clipped on the other sides.
                .overlay(alignment: .topLeading) {
                    if let thumbnail {
                        Image(decorative: thumbnail, scale: 2)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: sample.symbol)
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                    }
                }
                .clipped()

            VStack(alignment: .leading, spacing: 2) {
                Text(sample.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(sample.detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2, reservesSpace: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12)
        }
        .clipShape(.rect(cornerRadius: 20))
        .themedCard(cornerRadius: 20)
        .contentShape(.rect(cornerRadius: 20))
        .task { if thumbnail == nil { thumbnail = sample.renderImage() } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(sample.title). \(sample.detail)")
        .accessibilityHint("Scans this sample for your household")
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
        ForEach(DemoSample.all) { SampleTile(sample: $0) }
    }
    .padding()
}
