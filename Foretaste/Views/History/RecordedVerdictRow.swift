import SwiftUI

/// One person's verdict as it was recorded.
struct RecordedVerdictRow: View {
    let verdict: RecordedVerdict

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verdict.avatar)
                .font(.title)
                .frame(width: 48, height: 48)
                .background(verdict.level.color.opacity(0.15), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(verdict.name).font(.headline)
                LevelBadge(level: verdict.level, compact: true)
                if !verdict.reasons.isEmpty {
                    Text(verdict.reasons.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding()
        .background(.background.secondary, in: .rect(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(verdict.level.color.opacity(0.4), lineWidth: 1.5))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(verdict.name): \(verdict.level == .ok ? "No listed concerns" : verdict.level.title). \(verdict.reasons.joined(separator: ", "))")
    }
}
