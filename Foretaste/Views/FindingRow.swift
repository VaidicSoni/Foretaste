import SwiftUI

/// One reason in a person's result: what was found, why it matters, and the
/// guideline it comes from. Foreign label words show their English meaning.
struct FindingRow: View {
    let finding: Finding
    let graph: IngredientGraph

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: finding.level.symbolName)
                .font(.body.weight(.semibold))
                .foregroundStyle(finding.level.color)
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(finding.title)
                    .font(.subheadline.weight(.semibold))
                Text(finding.reason)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let translation {
                    Label(translation, systemImage: "character.book.closed")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let source = finding.source {
                    Text("Source: \(source)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(finding.level.title): \(finding.title). \(finding.reason) \(translation ?? "")")
    }

    /// "“ARACHIDES” is French for peanut" — from the bundled graph, so it
    /// works offline without a translation service.
    private var translation: String? {
        guard let language = finding.language, language != "en",
              let term = finding.printedTerms.first,
              let conceptID = finding.conceptID,
              let concept = graph.concept(conceptID)
        else { return nil }
        let languageName = Locale(identifier: "en").localizedString(forLanguageCode: language) ?? language
        return "“\(term)” is \(languageName) for \(concept.name.lowercased())"
    }
}
