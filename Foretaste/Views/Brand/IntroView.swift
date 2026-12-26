import SwiftUI

/// A short welcome each time the app opens: the lid lifts, the mascot
/// blinks, and the name and tagline appear. About 1.6 seconds; a tap skips
/// it. With Reduce Motion it simply fades in and out.
struct IntroView: View {
    let onFinish: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverOn

    @State private var lidOpen = 0.0
    @State private var eyesOpen = 1.0
    @State private var showsTitle = false
    @State private var finished = false

    var body: some View {
        ZStack {
            BrandBackground()

            VStack(spacing: 28) {
                PeekLogo(lidOpen: lidOpen, eyesOpen: eyesOpen)
                    .frame(maxWidth: 260, maxHeight: 260)

                VStack(spacing: 8) {
                    Text("Foretaste")
                        .font(.largeTitle.weight(.heavy))
                        // The wordmark is the brand, so it stays rounded in every theme.
                        .fontDesign(.rounded)
                    Text("Know before you bite.")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .opacity(showsTitle ? 1 : 0)
            }
            .padding()
        }
        .contentShape(.rect)
        .onTapGesture(perform: finish)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Foretaste. Know before you bite.")
        .accessibilityAddTraits(.isHeader)
        .task { await play() }
    }

    private func play() async {
        if reduceMotion || voiceOverOn {
            // No movement; just a brief, readable title card.
            lidOpen = 1
            withAnimation(.easeIn(duration: 0.3)) { showsTitle = true }
            try? await Task.sleep(for: .seconds(voiceOverOn ? 1.2 : 1.0))
            finish()
            return
        }
        try? await Task.sleep(for: .seconds(0.25))
        withAnimation(.spring(duration: 0.55, bounce: 0.35)) { lidOpen = 1 }
        withAnimation(.easeOut(duration: 0.4).delay(0.3)) { showsTitle = true }
        try? await Task.sleep(for: .seconds(0.75))
        // One friendly blink.
        withAnimation(.easeInOut(duration: 0.09)) { eyesOpen = 0 }
        try? await Task.sleep(for: .seconds(0.12))
        withAnimation(.easeInOut(duration: 0.12)) { eyesOpen = 1 }
        try? await Task.sleep(for: .seconds(0.5))
        finish()
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}
