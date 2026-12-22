import SwiftUI

/// One person's result: who, the level as icon + word, a plain sentence,
/// and every reason.
struct PersonVerdictCard: View {
    let verdict: PersonVerdict
    let explanation: String
    let graph: IngredientGraph
    /// Large type with one instruction; reasons start collapsed.
    var isSimple = false
    /// Lets the "Concerns" rotor jump straight to this card.
    var rotorNamespace: Namespace.ID?
    /// Offered to VoiceOver and Voice Control as a custom action.
    var onReadAloud: (() -> Void)?

    @State private var showsDetails: Bool?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if isSimple && !explanation.contains(verdict.level.guidance) {
                Text(verdict.level.guidance)
                    .font(.title2.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(explanation)
                .font(isSimple ? .title3 : .body)
                .fixedSize(horizontal: false, vertical: true)

            if !verdict.findings.isEmpty {
                DisclosureGroup(isExpanded: expanded) {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(verdict.findings) { finding in
                            FindingRow(finding: finding, graph: graph)
                        }
                    }
                    .padding(.top, 8)
                } label: {
                    Text(verdict.findings.count == 1 ? "1 reason" : "\(verdict.findings.count) reasons")
                        .font(.subheadline.weight(.medium))
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        // A neutral surface keeps the text readable; the level's colour is
        // only a cue in the border and avatar ring, and the badge (icon +
        // word) carries the meaning.
        .background(.background.secondary, in: .rect(cornerRadius: 28))
        .overlay {
            RoundedRectangle(cornerRadius: 28)
                .strokeBorder(verdict.level.color.opacity(0.45), lineWidth: isSimple ? 3 : 1.5)
                .accessibilityHidden(true)
        }
    }

    /// Avatar beside name and badge; stacked at accessibility text sizes so
    /// the name never truncates.
    private var header: some View {
        let layout = typeSize.isAccessibilitySize || isSimple
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text(verdict.person.avatar)
                .font(.largeTitle)
                .frame(width: 56, height: 56)
                .background(verdict.level.color.opacity(0.15), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: isSimple ? 8 : 4) {
                Text(verdict.person.name)
                    .font(isSimple ? .title.weight(.bold) : .title3.weight(.bold))
                LevelBadge(level: verdict.level, prominent: isSimple)
            }
            if !typeSize.isAccessibilitySize && !isSimple {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(verdict.person.name): \(verdict.headline)")
        .accessibilityAddTraits(.isHeader)
        .accessibilityActions {
            if let onReadAloud {
                Button("Read \(verdict.person.name)'s result aloud", action: onReadAloud)
            }
        }
        .modifier(RotorEntry(id: verdict.id, namespace: rotorNamespace))
    }

    /// Reasons are open by default, but closed in Simple results so the
    /// instruction stays the first thing read.
    private var expanded: Binding<Bool> {
        Binding(
            get: { showsDetails ?? !isSimple },
            set: { showsDetails = $0 }
        )
    }
}

/// Applies `accessibilityRotorEntry` only when a namespace is supplied
/// (the guided demo shows cards without a rotor).
private struct RotorEntry: ViewModifier {
    let id: String
    let namespace: Namespace.ID?

    func body(content: Content) -> some View {
        if let namespace {
            content.accessibilityRotorEntry(id: id, in: namespace)
        } else {
            content
        }
    }
}
