import PhotosUI
import SwiftUI

/// One step of a scan in steps: what to photograph, the photo once taken,
/// and buttons to take, choose or remove it.
struct PhotoSlotRow: View {
    let role: ScanPhotoRole
    let image: CGImage?
    let onCamera: () -> Void
    let onPick: (PhotosPickerItem) -> Void
    let onRemove: () -> Void

    @State private var item: PhotosPickerItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                thumbnail
                VStack(alignment: .leading, spacing: 4) {
                    Text(role.title)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(role.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if image != nil {
                        Label("Photo added", systemImage: "checkmark.circle.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tint)
                    }
                }
            }
            .accessibilityElement(children: .combine)

            // Wraps onto two lines at large text sizes instead of squeezing.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { buttons }
                VStack(alignment: .leading, spacing: 10) { buttons }
            }
            .buttonStyle(.glass)
        }
        .padding(.vertical, 6)
        .onChange(of: item) { _, picked in
            guard let picked else { return }
            item = nil
            onPick(picked)
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if CameraPicker.isAvailable {
            Button(image == nil ? "Take photo" : "Retake", systemImage: "camera", action: onCamera)
                .accessibilityLabel(image == nil ? "Take photo of the \(role.title.lowercased())" : "Retake the \(role.title.lowercased())")
        }
        PhotosPicker(selection: $item, matching: .images) {
            Label("Choose", systemImage: "photo.on.rectangle")
        }
        .accessibilityLabel("Choose a photo of the \(role.title.lowercased())")
        if image != nil {
            Button("Remove", systemImage: "trash", role: .destructive, action: onRemove)
                .accessibilityLabel("Remove the \(role.title.lowercased()) photo")
        }
    }

    private var thumbnail: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: role.symbolName)
                    .font(.title)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.quaternary)
            }
        }
        .frame(width: 72, height: 72)
        .clipShape(.rect(cornerRadius: 14))
        .accessibilityHidden(true)
    }
}
