import SwiftUI

/// "Scan in steps": up to three photos of one package. The ingredient list
/// is checked for every person; the front gives the name; the nutrition
/// panel lets Foretaste check sodium, sugar and potassium.
struct MultiPhotoScanView: View {
    let onCheck: (ScanPhotos) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var model = MultiPhotoScanViewModel()
    @State private var cameraRole: ScanPhotoRole?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(ScanPhotoRole.allCases) { role in
                        PhotoSlotRow(
                            role: role,
                            image: model.photos[role],
                            onCamera: { cameraRole = role },
                            onPick: { item in Task { await model.load(item, for: role) } },
                            onRemove: { withAnimation { model.remove(role) } }
                        )
                    }
                } footer: {
                    Text("Each photo is read on its own, on this device. Nothing is uploaded.")
                }
            }
            .themedListBackground()
            .navigationTitle("Scan in steps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                Button {
                    guard let photos = model.scanPhotos else { return }
                    dismiss()
                    onCheck(photos)
                } label: {
                    Label("Check", systemImage: "checkmark.shield")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .disabled(!model.canCheck)
                .accessibilityHint(model.canCheck ? "" : "Add a photo of the ingredient list first")
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .fullScreenCover(item: $cameraRole) { role in
                CameraPicker { photo in model.set(photo, for: role) }
                    .ignoresSafeArea()
            }
            .alert("Couldn't add the photo", item: $model.errorMessage) { _ in
                Button("OK", role: .cancel) {}
            } message: { message in
                Text(message)
            }
        }
    }
}
