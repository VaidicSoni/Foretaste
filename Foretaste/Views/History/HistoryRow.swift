import SwiftUI
import UIKit

/// A past scan: thumbnail, food, time, and everyone's level.
struct HistoryRow: View {
    let record: ScanRecord

    var body: some View {
        HStack(spacing: 12) {
            thumbnail
                .frame(width: 56, height: 56)
                .clipShape(.rect(cornerRadius: 12))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(record.foodName)
                    .font(.headline)
                    .lineLimit(1)
                Text(record.date, format: .dateTime.hour().minute())
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    // The overall level in words, so the row never relies on
                    // icon colour alone; per-person icons follow.
                    LevelBadge(level: record.overallLevel, compact: true)
                    ForEach(record.verdicts, id: \.self) { verdict in
                        HStack(spacing: 2) {
                            Text(verdict.avatar)
                            Image(systemName: verdict.level.symbolName)
                                .foregroundStyle(verdict.level.color)
                        }
                        .font(.footnote)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let data = record.imageData, let image = UIImage(data: data) {
            // Anchored top-leading, where the product name is printed.
            Rectangle().fill(.quaternary)
                .overlay(alignment: .topLeading) {
                    Image(uiImage: image).resizable().scaledToFill()
                }
                .clipped()
        } else {
            Rectangle().fill(.quaternary)
                .overlay(Image(systemName: "photo").foregroundStyle(.secondary))
        }
    }

    private var accessibilityText: String {
        let people = record.verdicts
            .map { "\($0.name): \($0.level == .ok ? "no listed concerns" : $0.level.title)" }
            .joined(separator: ", ")
        return "\(record.foodName), \(record.date.formatted(date: .omitted, time: .shortened)). \(people)"
    }
}
