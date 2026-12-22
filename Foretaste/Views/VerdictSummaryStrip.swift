import SwiftUI

/// One chip per person at the top of a result: avatar, name, and the level
/// as icon + word, so the whole household's answer is visible at a glance.
struct VerdictSummaryStrip: View {
    let verdicts: [PersonVerdict]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(verdicts) { verdict in
                    HStack(spacing: 8) {
                        Text(verdict.person.avatar)
                        Text(verdict.person.name)
                            .font(.subheadline.weight(.semibold))
                        Label(verdict.level.title, systemImage: verdict.level.symbolName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(verdict.level.color)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(.regularMaterial, in: .capsule)
                    .overlay(Capsule().strokeBorder(verdict.level.color.opacity(0.5), lineWidth: 1.5))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(verdict.person.name): \(verdict.headline)")
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }
}
