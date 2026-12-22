import SwiftUI

/// Shown while a photo is being read: the photo, the mascot peeking, a
/// standard progress spinner and one plain sentence. Kept still and simple
/// so it reads the same for everyone and works on every device.
struct ScanningOverlay: View {
    let image: CGImage?

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.regularMaterial)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 24))
                        .shadow(color: .black.opacity(0.15), radius: 16, y: 8)
                        .frame(maxWidth: 380, maxHeight: 340)
                }

                VStack(spacing: 14) {
                    PeekLogo()
                        .frame(width: 96, height: 96)
                    HStack(spacing: 12) {
                        ProgressView()
                            .controlSize(.large)
                        Text("Reading the label…")
                            .font(.title3.weight(.semibold))
                    }
                    Text("This takes a few seconds.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .padding(24)
                .background(.background, in: .rect(cornerRadius: 28))
            }
            .padding(32)
        }
        .transition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Reading the label. This takes a few seconds.")
        .accessibilityAddTraits(.updatesFrequently)
    }
}
