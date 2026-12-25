import PhotosUI
import SwiftData
import SwiftUI

/// The whole app when Assistive Access is on: one question, three large
/// choices, and results in the simple layout. Settings, history and
/// household editing are left to the trusted supporter in the full app.
struct AssistiveAccessRootView: View {
    @Environment(AppModel.self) private var app
    @Query(sort: \Person.sortIndex) private var people: [Person]

    @State private var model = ScanViewModel()
    @State private var showsCamera = false
    @State private var photoItem: PhotosPickerItem?

    private var diners: [PersonProfile] { app.table.people(from: people.map(\.profile)) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if diners.isEmpty {
                    ContentUnavailableView(
                        "No one is set up yet",
                        systemImage: "person.crop.circle.badge.questionmark",
                        description: Text("Ask the person who helps you to add your food needs in Foretaste.")
                    )
                } else {
                    Text("Is this food OK for \(app.table.summary(household: people.map(\.profile)))?")
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)

                    if CameraPicker.isAvailable {
                        bigButton("Take a photo", systemImage: "camera.fill") { showsCamera = true }
                    }
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        // Built inline: PhotosPicker's label closure isn't main-actor isolated.
                        Label("Choose a photo", systemImage: "photo.fill")
                            .font(.title.weight(.bold))
                            .foregroundStyle(Color.onAccent)
                            .frame(maxWidth: .infinity, minHeight: 72)
                    }
                    .buttonStyle(.borderedProminent)
                    bigButton("Try an example", systemImage: "sparkles") {
                        Task { await model.scan(sample: .peanutShortbread, people: diners, app: app) }
                    }
                }
            }
            .padding()
            .disabled(model.isScanning)
            .overlay {
                if model.isScanning { ScanningOverlay(image: model.scanningImage) }
            }
            .navigationTitle("Foretaste")
            .assistiveAccessNavigationIcon(systemImage: "fork.knife")
            .navigationDestination(item: $model.result) { result in
                ResultView(result: result, useAI: model.resultUsedAI)
            }
            .fullScreenCover(isPresented: $showsCamera) {
                CameraPicker { photo in
                    Task { await model.scan(photo: photo, people: diners, app: app) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                photoItem = nil
                Task { await model.scan(item: item, people: diners, app: app) }
            }
            .alert("Couldn't scan", item: $model.errorMessage) { _ in
                Button("OK", role: .cancel) {}
            } message: { message in
                Text(message)
            }
        }
    }

    private func bigButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { bigLabel(title, systemImage: systemImage) }
            .buttonStyle(.borderedProminent)
    }

    private func bigLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.title.weight(.bold))
            .foregroundStyle(Color.onAccent)
            .frame(maxWidth: .infinity, minHeight: 72)
    }
}
