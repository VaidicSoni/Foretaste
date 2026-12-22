import SwiftUI

/// A two-minute story that shows what Foretaste does, using the bundled
/// Rivera family and sample labels. Works offline on any device.
struct GuidedDemoView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @State private var model = GuidedDemoViewModel()
    /// The current step's sample, rendered once per step rather than on every redraw.
    @State private var sampleImage: CGImage?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ProgressView(value: Double(model.index + 1), total: Double(model.steps.count))
                        .tint(theme.accent)
                        .accessibilityLabel("Step \(model.index + 1) of \(model.steps.count)")

                    VStack(alignment: .leading, spacing: 8) {
                        Text(model.step.title)
                            .font(.largeTitle.weight(.bold))
                            .fontDesign(.rounded)
                            .accessibilityAddTraits(.isHeader)
                        Text(model.step.story)
                            .font(.title3)
                            .foregroundStyle(.primary.opacity(0.8))
                    }

                    if model.step.sample == nil {
                        HouseholdStrip(people: app.demoHousehold.people)
                    } else {
                        scanArea
                    }
                }
                .padding()
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .id(model.index)
                .transition(.blurReplace)
            }
            .background { BrandBackground() }
            .scrollEdgeEffectStyle(.soft, for: .all)
            .navigationTitle("Guided demo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                GuidedDemoControls(model: model, onScan: scan, onDone: { dismiss() })
            }
            .navigationDestination(for: ScanResult.self) { result in
                ResultView(result: result, useAI: model.usedAI(app: app))
            }
            .task(id: model.index) {
                sampleImage = model.step.sample?.renderImage()
            }
        }
    }

    private func scan() {
        Task { await model.scanCurrentStep(app: app) }
    }

    @ViewBuilder
    private var scanArea: some View {
        if let sample = model.step.sample, let image = sampleImage {
            // The label stays on screen after scanning (smaller), so it's
            // clear what the verdicts are about.
            Image(image, scale: 2, label: Text("Sample photo: \(sample.title)"))
                .resizable()
                .scaledToFit()
                .clipShape(.rect(cornerRadius: 24))
                .shadow(color: .black.opacity(0.15), radius: 16, y: 8)
                .frame(maxHeight: model.currentResult == nil ? 380 : 180)
                .frame(maxWidth: .infinity)
                .animation(.smooth, value: model.currentResult == nil)
        }

        if let result = model.currentResult {
            if !model.step.allowAI {
                Label(result.readMethod.title, systemImage: result.readMethod.symbolName)
                    .font(.subheadline.weight(.semibold))
            }
            VStack(spacing: 16) {
                ForEach(result.assessment.verdictsBySeverity) { verdict in
                    PersonVerdictCard(
                        verdict: verdict,
                        explanation: ExplanationService.template(for: verdict, foodName: result.assessment.food.name),
                        graph: app.graph
                    )
                }
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))

            NavigationLink(value: result) {
                Label("See the full result", systemImage: "doc.text.magnifyingglass")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .controlSize(.large)
        }
    }
}
