import SwiftUI

/// The scanned photo with a box over every word that triggered a finding.
struct HighlightedImageView: View {
    struct Highlight: Identifiable {
        let id: String
        let box: CGRect
        let level: Level
        let label: String
    }

    let image: CGImage
    let highlights: [Highlight]

    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(decorative: image, scale: 1)
            .resizable()
            .scaledToFit()
            .overlay {
                GeometryReader { proxy in
                    ForEach(highlights) { highlight in
                        let rect = scaled(highlight.box, to: proxy.size)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(highlight.level.color.opacity(0.18))
                            .strokeBorder(highlight.level.color, lineWidth: 3)
                            .frame(width: rect.width, height: rect.height)
                            .position(x: rect.midX, y: rect.midY)
                            .shadow(color: highlight.level.color.opacity(pulse ? 0.8 : 0.2), radius: pulse ? 8 : 2)
                    }
                }
            }
            .clipShape(.rect(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.quaternary))
            .onAppear {
                guard !reduceMotion, !highlights.isEmpty else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatCount(3, autoreverses: true)) { pulse = true }
            }
            .accessibilityElement()
            .accessibilityLabel(accessibilitySummary)
            .accessibilityAddTraits(.isImage)
    }

    /// Normalized (0…1, top-left) box → view coordinates, padded so the box
    /// sits around the word rather than on it.
    private func scaled(_ box: CGRect, to size: CGSize) -> CGRect {
        CGRect(
            x: box.minX * size.width,
            y: box.minY * size.height,
            width: box.width * size.width,
            height: box.height * size.height
        )
        .insetBy(dx: -4, dy: -3)
    }

    private var accessibilitySummary: String {
        guard !highlights.isEmpty else { return "Scanned photo. Nothing highlighted." }
        let parts = highlights.map(\.label)
        return "Scanned photo. Highlighted: " + Array(Set(parts)).sorted().joined(separator: "; ")
    }
}
