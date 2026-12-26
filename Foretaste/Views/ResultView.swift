import SwiftUI
import TipKit

/// The answer for one scan: every person's verdict first, then the photo
/// with highlights, then what was read and how.
struct ResultView: View {
    @State private var model: ResultViewModel
    @State private var showsLabelDetails = false
    /// Shows the result tips one after another instead of both at once on
    /// the first result, which was crowded.
    @State private var tips = TipGroup(.ordered) {
        ReadAloudTip()
        HighlightTip()
    }
    @Namespace private var concernsRotor
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverOn
    @Environment(\.accessibilityAssistiveAccessEnabled) private var assistiveAccess
    @AppStorage(AccessibilityPreferences.simpleResultsKey) private var prefersSimple = false
    @AppStorage(AccessibilityPreferences.autoReadKey) private var autoRead = false

    /// Assistive Access always gets the simple layout.
    private var isSimple: Bool { prefersSimple || assistiveAccess }
    /// Typed ingredients have no photo worth showing; the card would only
    /// repeat the text listed under "What we read".
    private var isTyped: Bool { model.result.readMethod == .typed }

    init(result: ScanResult, useAI: Bool) {
        _model = State(initialValue: ResultViewModel(result: result, useAI: useAI))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                // Inline, not a popover: popovers on the pinned toolbar
                // button never appeared.
                TipView(tips.currentTip as? ReadAloudTip)

                // Verdicts come first so VoiceOver reaches them before anything else.
                VStack(spacing: 16) {
                    ForEach(model.orderedVerdicts) { verdict in
                        PersonVerdictCard(
                            verdict: verdict,
                            explanation: model.explanations[verdict.id] ?? verdict.headline,
                            graph: app.graph,
                            isSimple: isSimple,
                            rotorNamespace: concernsRotor,
                            onReadAloud: { app.speech.speak(model.spokenLines(for: verdict)) }
                        )
                    }
                }
                // Jump between only the people with a concern, skipping
                // "No listed concerns" cards.
                .accessibilityRotor("Concerns") {
                    ForEach(model.orderedVerdicts.filter { $0.level > .ok }) { verdict in
                        AccessibilityRotorEntry("\(verdict.person.name): \(verdict.level.title)", id: verdict.id, in: concernsRotor)
                    }
                }

                if !model.assessment.notices.isEmpty {
                    NoticesSection(notices: model.assessment.notices)
                }

                if !needsNutritionPanel.isEmpty {
                    NutritionPanelHint(names: needsNutritionPanel)
                }

                if isSimple && !showsLabelDetails {
                    Button(isTyped ? "Show what was read" : "Show the photo and what was read", systemImage: "doc.text.magnifyingglass") {
                        withAnimation(.smooth) { showsLabelDetails = true }
                    }
                    .buttonStyle(.glass)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                } else {
                    labelDetails
                }

                DisclaimerFooter()
            }
            .padding()
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .background(alignment: .top) {
            BrandBackground(accent: model.assessment.overallLevel.color)
                .frame(height: 360)
                .mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom))
                .ignoresSafeArea(edges: .top)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .toolbarVisibility(.hidden, for: .tabBar)
        .navigationTitle(model.foodName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarPinnedTrailing) {
                Button {
                    if app.speech.isSpeaking { app.speech.stop() } else { app.speech.speak(model.spokenLines) }
                } label: {
                    Label(app.speech.isSpeaking ? "Stop reading" : "Read aloud",
                          systemImage: app.speech.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: model.shareText, subject: Text(model.foodName)) {
                    Label("Share result", systemImage: "square.and.arrow.up")
                }
            }
        }
        .levelHaptics(model.assessment.overallLevel, trigger: model.result.id.uuidString)
        .task {
            announceResult()
            await model.loadExplanations()
        }
        .onDisappear { app.speech.stop() }
    }

    @ViewBuilder
    private var labelDetails: some View {
        if !isTyped {
            sectionTitle("On the label")
            if !model.highlights.isEmpty {
                TipView(tips.currentTip as? HighlightTip)
            }
            HighlightedImageView(image: model.result.image, highlights: model.highlights)
                .frame(maxHeight: 480)
                .frame(maxWidth: .infinity)
        }

        LabelReadingSection(result: model.result, graph: app.graph)

        if let nutrition = model.assessment.food.nutrition {
            NutritionSection(nutrition: nutrition, image: model.result.nutritionImage,
                             tableBox: model.result.nutritionTableBox)
        }
    }

    /// People whose condition needs the nutrition panel, when none was scanned.
    private var needsNutritionPanel: [String] {
        guard model.assessment.food.nutrition == nil, !isTyped else { return [] }
        let conditions = Set(app.graph.data.nutrientRules.map(\.condition))
        return model.orderedVerdicts.map(\.person)
            .filter { !conditions.isDisjoint(with: $0.conditions) }
            .map(\.name)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(model.foodName)
                    .font(.largeTitle.weight(.bold))
                    .lineLimit(3)
                Label(model.result.readMethod.title, systemImage: model.result.readMethod.symbolName)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(model.foodName). \(model.result.readMethod.title)")
            .accessibilityAddTraits(.isHeader)

            VerdictSummaryStrip(verdicts: model.orderedVerdicts)
        }
        .padding(.top, 8)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.title3.weight(.bold))
            .accessibilityAddTraits(.isHeader)
    }

    /// VoiceOver users hear the whole household's answer straight away,
    /// without having to find the cards; others can opt in to hearing it
    /// read aloud.
    private func announceResult() {
        if voiceOverOn {
            var announcement = AttributedString(model.summary)
            announcement.accessibilitySpeechAnnouncementPriority = .high
            AccessibilityNotification.Announcement(announcement).post()
        } else if autoRead {
            app.speech.speak(model.spokenLines)
        }
    }
}
