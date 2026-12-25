import SwiftUI

/// "What we read": every ingredient as understood, so a person can check
/// Foretaste's reading against the package.
struct LabelReadingSection: View {
    let result: ScanResult
    let graph: IngredientGraph

    @State private var showsRawText = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What we read")
                .font(.title3.weight(.bold))
                .accessibilityAddTraits(.isHeader)

            if result.assessment.items.isEmpty {
                Text("No ingredients could be read.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(result.assessment.items.enumerated()), id: \.offset) { _, item in
                    row(for: item)
                }
            }

            if !result.ocr.isEmpty {
                DisclosureGroup(result.readMethod == .typed ? "Text you typed" : "Text found on the photo", isExpanded: $showsRawText) {
                    Text(result.ocr.text)
                        .font(.callout.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 6)
                }
                .font(.subheadline)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: 28))
    }

    private func row(for item: LabelItem) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: icon(for: item))
                .foregroundStyle(item.isRecognized && item.confirmedOnLabel ? Color.secondary : Color.orange)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.text)
                    .font(.subheadline)
                if let meaning = meaning(of: item) {
                    Text(meaning).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if let tag = tag(for: item) {
                Text(tag)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.quaternary, in: Capsule())
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func icon(for item: LabelItem) -> String {
        if !item.confirmedOnLabel { return "exclamationmark.magnifyingglass" }
        return item.isRecognized ? "checkmark" : "questionmark"
    }

    /// English names of what the item was recognized as, when they differ
    /// from the printed words (translations and derivatives).
    private func meaning(of item: LabelItem) -> String? {
        if !item.confirmedOnLabel { return "Not found in the label text, so not trusted" }
        guard item.isRecognized else { return "Unrecognized" }
        let names = item.matches.compactMap { graph.concept($0.conceptID)?.name }
        let unique = names.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        let joined = unique.joined(separator: ", ")
        return joined.caseInsensitiveCompare(item.text) == .orderedSame ? nil : joined
    }

    private func tag(for item: LabelItem) -> String? {
        switch item.statement {
        case .ingredient: nil
        case .contains: "Contains"
        case .mayContain: "May contain"
        case .likely: "Likely"
        }
    }
}
