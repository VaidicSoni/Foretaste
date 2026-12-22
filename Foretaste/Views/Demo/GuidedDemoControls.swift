import SwiftUI

/// The floating Liquid Glass controls under the guided demo.
///
/// The main button changes role as the story moves on — "Scan it", then
/// "Next", then "Done" — and the Back button appears after the first step.
/// Both live in one `GlassEffectContainer` with stable glass IDs, so the
/// shapes morph into each other instead of popping.
struct GuidedDemoControls: View {
    let model: GuidedDemoViewModel
    let onScan: () -> Void
    let onDone: () -> Void

    @Namespace private var glass

    private var needsScan: Bool { model.step.sample != nil && model.currentResult == nil }

    var body: some View {
        GlassEffectContainer(spacing: 16) {
            HStack(spacing: 12) {
                if model.index > 0 {
                    Button {
                        withAnimation(.smooth) { model.back() }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title3.weight(.semibold))
                            .frame(width: 30, height: 30)
                    }
                    .accessibilityLabel("Back")
                    .buttonStyle(.glass)
                    .controlSize(.large)
                    .glassEffectID("back", in: glass)
                }

                Button(action: primaryAction) {
                    Group {
                        if model.isScanning {
                            ProgressView()
                                .accessibilityLabel("Scanning")
                        } else {
                            Label(primaryTitle, systemImage: primarySymbol)
                                .contentTransition(.symbolEffect(.replace))
                        }
                    }
                    .font(.headline)
                    .foregroundStyle(Color.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 30)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .disabled(model.isScanning)
                .glassEffectID("primary", in: glass)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .animation(.smooth, value: model.index)
        .animation(.smooth, value: needsScan)
    }

    private var primaryTitle: String {
        if needsScan { return "Scan it" }
        return model.isLast ? "Done" : "Next"
    }

    private var primarySymbol: String {
        if needsScan { return "camera.viewfinder" }
        return model.isLast ? "checkmark" : "arrow.right"
    }

    private func primaryAction() {
        if needsScan {
            onScan()
        } else if model.isLast {
            onDone()
        } else {
            withAnimation(.smooth) { model.next() }
        }
    }
}
