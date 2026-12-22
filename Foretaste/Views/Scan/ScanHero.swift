import SwiftUI

/// The top of the scan screen: the mascot and the tagline.
struct ScanHero: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            // At the largest text sizes the words get the whole width.
            if !typeSize.isAccessibilitySize {
                PeekLogo()
                    .frame(width: 72, height: 72)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Know before you bite.")
                    .font(.largeTitle.weight(.bold))
                    .fontDesign(.rounded)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Point at a label, a label in another language, or food with no label at all.")
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary.opacity(0.8))
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 20)
    }
}
