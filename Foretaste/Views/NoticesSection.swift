import SwiftUI

/// Problems with the scan itself that apply to everyone (hard to read,
/// no printed label…).
struct NoticesSection: View {
    let notices: [Finding]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(notices) { notice in
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(notice.title).font(.subheadline.weight(.semibold))
                        Text(notice.reason).font(.subheadline).foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: notice.level.symbolName)
                        .foregroundStyle(notice.level.color)
                        .accessibilityHidden(true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.yellow.opacity(0.5), lineWidth: 1.5))
    }
}
