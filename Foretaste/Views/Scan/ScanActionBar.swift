import PhotosUI
import SwiftUI

/// The floating Liquid Glass controls at the bottom of the scan screen:
/// the main "Scan food" action, plus photo-library and "type ingredients"
/// buttons beside it.
///
/// They sit in one `GlassEffectContainer` so the two shapes render together
/// and blend as they move, as the design guidelines recommend for
/// neighbouring glass controls.
struct ScanActionBar: View {
    @Binding var photoItem: PhotosPickerItem?
    let isEnabled: Bool
    let onCamera: () -> Void
    let onType: () -> Void

    @Namespace private var glass

    var body: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                if CameraPicker.isAvailable {
                    Button(action: onCamera) {
                        Label("Scan food", systemImage: "camera.fill")
                            .font(.headline)
                            .foregroundStyle(Color.onAccent)
                            .frame(maxWidth: .infinity, minHeight: 34)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .glassEffectID("camera", in: glass)
                }

                if CameraPicker.isAvailable {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.title3)
                            .frame(width: 34, height: 34)
                    }
                    .accessibilityLabel("Choose a photo")
                    .buttonStyle(.glass)
                    .controlSize(.large)
                    .glassEffectID("library", in: glass)
                } else {
                    // No camera (Simulator, Mac): the library is the main action.
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Choose a photo", systemImage: "photo.on.rectangle")
                            .font(.headline)
                            .foregroundStyle(Color.onAccent)
                            .frame(maxWidth: .infinity, minHeight: 34)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .glassEffectID("library", in: glass)
                }

                Button(action: onType) {
                    Image(systemName: "keyboard")
                        .font(.title3)
                        .frame(width: 34, height: 34)
                }
                .accessibilityLabel("Type ingredients")
                .accessibilityInputLabels(["Type ingredients", "Paste ingredients", "Keyboard"])
                .buttonStyle(.glass)
                .controlSize(.large)
                .glassEffectID("type", in: glass)
            }
        }
        .disabled(!isEnabled)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
}
