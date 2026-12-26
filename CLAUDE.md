# Foretaste

iOS/iPadOS app for the Swift Student Challenge 2027. Point the camera at any food (packaged label, label in another language, unlabeled food, menu) and tell each person in a household whether it is a concern for them, and why. Tagline: "Know before you bite."

No fixed timeline: build continuously toward a polished, finished product. MVP before stretch features.

## Hard constraints
- Xcode 27, Swift 6, SwiftUI, iOS/iPadOS 27. Must also run as an iPad app on Mac.
- 100% offline. No network calls, no accounts, no third-party packages. Never use `PrivateCloudComputeLanguageModel`.
- Must work WITHOUT Apple Intelligence: check `SystemLanguageModel` availability and fall back to Vision OCR + a rule-based parser and template explanations.
- All UI text in English. Full VoiceOver labels, Dynamic Type, verdicts shown by icon + word, never colour alone.
- The app never says a food is "safe". Best result: "No listed concerns found. Always double-check the label."

## Architecture: "the model reads, the code decides"
- Foundation Models (image `Attachment` + tool calling + `@Generable`) ONLY extracts structured data and writes plain-language explanations.
- A deterministic Swift `SafetyEngine` makes every verdict from ParsedFood + `PersonProfile`s + bundled `ingredient_graph.json`.
- Levels: ok < unverified < caution < avoid. Low legibility (<0.7), unlabeled food, or model/OCR disagreement ⇒ at least unverified. Exception: a single whole food that exactly matches a known concept (an apple, an egg) is checked as itself, since it has no hidden ingredients. Severe allergy + "may contain" ⇒ avoid.
- Every ingredient the model returns must be fuzzy-matched in the Vision OCR text; unmatched items are flagged, not trusted. Unknown ingredients are listed as "Unrecognized".

## Project layout
- `Foretaste/Models` – SwiftData `Person`, value-type `PersonProfile` (what the engine uses), `Level`, `Severity`, `LifeStage`, `DemoHousehold`.
- `Foretaste/Engine` – `IngredientGraph` (alias index, parents, phrase lists), `TextNormalizer`, graph Codable types. Pure Swift, `nonisolated`, `Sendable`.
- `Foretaste/Resources` – `ingredient_graph.json`, `demo_household.json`, `common_dishes.json`.
- `Foretaste/Scanning` – Vision OCR, image classifier, `FallbackParser` (no-AI reader), `DishCatalog`, `ScanPipeline`.
- `Foretaste/AI` – Foundation Models `LabelReader` and `ExplanationService` (output validated, template fallback).
- `Foretaste/App` – `AppModel` (environment-wide services/settings), `SpeechService`.
- `Foretaste/Demo` – sample labels drawn in SwiftUI and rendered to images; guided demo steps.
- `Foretaste/ViewModels`, `Foretaste/Views` – `@Observable` view models and SwiftUI screens (onboarding, scan, result, household, about).
- `ForetasteTests` – Swift Testing suites; they load the real bundled JSON.

## Ingredient graph conventions (`ingredient_graph.json`)
- Aliases keyed by language code. Prefix an alias with `*` to match it inside longer words (German compounds: `*milch` matches "Vollmilchpulver"). CJK/Thai aliases always match as substrings.
- Longest alias wins and claims its span, so add a longer alias to fix a false positive (e.g. `*kokosmilch` → coconut, `乳化剤` → emulsifier).
- An alias must belong to exactly one concept (enforced by `everyAliasResolvesToItsOwnConcept`).
- Every medication / condition / life-stage rule must cite a `source`.
- Everyday ingredients are `kind: common` so they're recognized instead of reported as unknown.

## Build & test
- App target default actor isolation is MainActor; engine types are marked `nonisolated`.
- Tests run from the shared `Foretaste` scheme (hosted in the app; `ENABLE_DEBUG_DYLIB = NO` so the test bundle links against the app binary).

## Code style
Small files, one type per file, MVVM with `@Observable` view models, async/await, no force unwraps, comments explaining WHY. After each change, list the files touched and how to test it.
