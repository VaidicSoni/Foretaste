import AppIntents
import PhotosUI
import SwiftData
import SwiftUI
import TipKit

/// The main screen: take or choose a photo, or try a sample.
///
/// Layout follows the Liquid Glass guidelines: scrolling content (hero,
/// guided demo, samples) sits in the content layer on standard materials,
/// and the scan controls float above it in a glass bar.
struct ScanHomeView: View {
    @Binding var startWithDemo: Bool
    @Binding var isShowingResult: Bool
    @Binding var showsWhosEating: Bool
    /// True while the "Who's eating?" card is on screen, so the tab bar's
    /// floating copy stays hidden until the card scrolls away.
    @Binding var isWhosEatingCardVisible: Bool
    var cameraRequest = 0

    @Environment(AppModel.self) private var app
    @Environment(\.modelContext) private var context
    @Query(sort: \Person.sortIndex) private var people: [Person]

    @State private var model = ScanViewModel()
    @State private var showsCamera = false
    @State private var photoItem: PhotosPickerItem?
    @State private var showsGuidedDemo = false
    @State private var showsTyping = false
    @State private var showsSteps = false

    private var profiles: [PersonProfile] { people.map(\.profile) }
    /// Who this scan is for: the household as set in "Who's eating?", plus guests.
    private var diners: [PersonProfile] { app.table.people(from: profiles) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ScanHero()

                    VStack(alignment: .leading, spacing: 24) {
                        Group {
                            if profiles.isEmpty && diners.isEmpty {
                                emptyHousehold
                            } else {
                                whosEatingCard
                            }
                        }
                        // Most of the card must be gone before the floating
                        // copy slides in, so the two never show at once.
                        .onScrollVisibilityChange(threshold: 0.3) { visible in
                            withAnimation(.smooth) { isWhosEatingCardVisible = visible }
                        }
                        guidedDemoCard
                        samples
                        SiriTipView(intent: ScanFoodIntent())
                            .siriTipViewStyle(.automatic)
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .background(alignment: .top) {
                BrandBackground()
                    .frame(height: 420)
                    .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
                    .ignoresSafeArea(edges: .top)
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .navigationTitle("Foretaste")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaBar(edge: .bottom) {
                ScanActionBar(
                    photoItem: $photoItem,
                    isEnabled: !diners.isEmpty && !model.isScanning,
                    onCamera: { showsCamera = true },
                    onSteps: { showsSteps = true },
                    onType: { showsTyping = true }
                )
            }
            .navigationDestination(item: $model.result) { result in
                ResultView(result: result, useAI: model.resultUsedAI)
            }
            .overlay {
                if model.isScanning { ScanningOverlay(image: model.scanningImage) }
            }
            .animation(.smooth, value: model.isScanning)
            .fullScreenCover(isPresented: $showsCamera) {
                CameraPicker { photo in
                    Task { await model.scan(photo: photo, people: diners, app: app) }
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showsTyping) {
                TypeIngredientsView { text, name in
                    model.check(typed: text, name: name, people: diners, app: app)
                }
            }
            .sheet(isPresented: $showsSteps) {
                MultiPhotoScanView { photos in
                    Task { await model.scan(photos: photos, people: diners, app: app) }
                }
            }
            .sheet(isPresented: $showsGuidedDemo) {
                GuidedDemoView()
            }
            .onChange(of: model.result) { old, result in
                isShowingResult = result != nil
                // Each new scan is saved once, when its result first appears.
                if let result, old?.id != result.id {
                    ScanHistoryStore.save(result, in: context)
                }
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
            .onChange(of: startWithDemo, initial: true) { _, wantsDemo in
                guard wantsDemo else { return }
                startWithDemo = false
                showsGuidedDemo = true
            }
            .onChange(of: cameraRequest) {
                if CameraPicker.isAvailable && !diners.isEmpty { showsCamera = true }
            }
        }
    }

    private var emptyHousehold: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("No one in your household yet", systemImage: "person.crop.circle.badge.plus")
                .font(.headline)
            Text("Add the people you shop and cook for in the Household tab, or load the demo family to look around.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack {
                Button("Load the demo family") {
                    try? app.demoHousehold.install(into: context)
                }
                Button("Quick check", systemImage: "bolt.fill") {
                    showsWhosEating = true
                }
            }
            .buttonStyle(.glass)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .themedCard(cornerRadius: 24)
    }

    /// Who the next scan is for, and a way to change it.
    private var whosEatingCard: some View {
        Button {
            showsWhosEating = true
        } label: {
            HStack(spacing: 14) {
                Text(diners.prefix(4).map(\.avatar).joined())
                    .font(.title2)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Who's eating?")
                        .font(.headline)
                    Text(app.table.summary(household: profiles))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
                Text(app.table.isCustom ? "Custom" : "Everyone")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.tint.opacity(0.15), in: .capsule)
                    .foregroundStyle(.tint)
            }
            .padding()
            .themedCard(cornerRadius: 24)
            .contentShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        // Only while this screen is on top: loading the demo family from a
        // sample makes this card appear just as the result is pushed, and a
        // popover from a hidden view covered the result and wouldn't close.
        .popoverTip(model.result == nil && !model.isScanning ? WhosEatingTip() : nil, arrowEdge: .top)
        .accessibilityLabel("Who's eating: \(app.table.summary(household: profiles))")
        .accessibilityHint("Choose household members, add guests, or start a quick check")
        .accessibilityInputLabels(["Who's eating", "Choose people"])
    }

    private var guidedDemoCard: some View {
        Button {
            showsGuidedDemo = true
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "play.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(.tint, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Guided demo").font(.headline)
                    Text("Meet the Rivera family — about two minutes.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding()
            .themedCard(cornerRadius: 24)
            .contentShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }

    private var samples: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Try a sample")
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            if diners.isEmpty {
                Text("No one added yet, so a sample loads the demo family first.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                ForEach(DemoSample.all) { sample in
                    Button {
                        Task { await scan(sample) }
                    } label: {
                        SampleTile(sample: sample)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .disabled(model.isScanning)
    }

    /// Scans a sample. With no one set up yet, loads the demo family first,
    /// so the very first tap shows a real result instead of doing nothing.
    private func scan(_ sample: DemoSample) async {
        var people = diners
        if people.isEmpty {
            try? app.demoHousehold.install(into: context)
            // @Query updates on the next render; read the new people now.
            let descriptor = FetchDescriptor<Person>(sortBy: [SortDescriptor(\.sortIndex)])
            people = ((try? context.fetch(descriptor)) ?? []).map(\.profile)
        }
        guard !people.isEmpty else { return }
        await model.scan(sample: sample, people: people, app: app)
    }
}
