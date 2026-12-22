import SwiftUI

/// Every guideline cited by the bundled rules, so anyone can check them.
struct SourcesView: View {
    @Environment(AppModel.self) private var app

    /// Collected from the graph rather than hard-coded, so the list always
    /// matches the rules the app actually uses.
    private var sources: [String] {
        var all = Set<String>()
        for concept in app.graph.allConcepts {
            let cited = [concept.source].compactMap { $0 }
                + concept.interactions.map(\.source)
                + concept.conditions.map(\.source)
                + concept.lifeStages.map(\.source)
            // One rule can cite several guidelines ("A; B"); list each once.
            for citation in cited {
                for part in citation.split(separator: ";") {
                    let trimmed = part.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty { all.insert(trimmed) }
                }
            }
        }
        return all.sorted()
    }

    var body: some View {
        List(sources, id: \.self) { source in
            Text(source).font(.subheadline)
        }
        .navigationTitle("Sources")
    }
}
