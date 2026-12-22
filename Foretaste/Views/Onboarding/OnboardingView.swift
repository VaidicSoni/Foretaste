import SwiftData
import SwiftUI

/// Three short pages, then a choice: try the demo family or set up your own.
struct OnboardingView: View {
    /// Called with `true` when the person chose the demo family.
    let onFinish: (Bool) -> Void

    @Environment(AppModel.self) private var app
    @Environment(\.modelContext) private var context
    @State private var page = 0
    @Namespace private var glass
    @AppStorage(AccessibilityPreferences.simpleResultsKey) private var simpleResults = false

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            symbol: "fork.knife.circle.fill",
            title: "Know before you bite",
            text: "Point your camera at any food — a label, a label in another language, or food with no label at all.",
            showsMascot: true
        ),
        OnboardingPage(
            symbol: "person.2.circle.fill",
            title: "Everyone at the table",
            text: "Foretaste checks the food for each person in your household: allergies, medicines, health conditions, diets, and pregnancy."
        ),
        OnboardingPage(
            symbol: "lock.shield.fill",
            title: "Private and careful",
            text: "Everything stays on this device and works offline. When Foretaste can't be sure, it says so instead of guessing."
        ),
    ]

    var body: some View {
        VStack(spacing: 24) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { index in
                    pages[index].tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            VStack(spacing: 16) {
                // One container so "Continue" morphs into the two final
                // choices instead of jumping; the fixed height keeps the
                // page dots still while it does.
                GlassEffectContainer(spacing: 12) {
                    VStack(spacing: 12) {
                        if page < pages.count - 1 {
                            continueButton
                        } else {
                            // Offered up front so people who want larger, plainer
                            // answers don't have to find it in Settings.
                            Toggle(isOn: $simpleResults) {
                                Label("Larger, simpler results", systemImage: "textformat.size.larger")
                                    .font(.headline)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.regularMaterial, in: .rect(cornerRadius: 18))
                            demoButton
                            setUpButton
                        }
                    }
                }
                .frame(minHeight: 180, alignment: .top)

                DisclaimerFooter()
            }
            .frame(maxWidth: 480)
            .padding(.horizontal)
            .padding(.bottom)
        }
        .background { BrandBackground() }
    }

    private var continueButton: some View {
        Button {
            withAnimation(.smooth) { page += 1 }
        } label: {
            Text("Continue").font(.headline).foregroundStyle(Color.onAccent).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .glassEffectID("primary", in: glass)
    }

    private var demoButton: some View {
        Button {
            try? app.demoHousehold.install(into: context)
            onFinish(true)
        } label: {
            Text("Try the demo family").font(.headline).foregroundStyle(Color.onAccent).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .glassEffectID("primary", in: glass)
    }

    private var setUpButton: some View {
        Button {
            onFinish(false)
        } label: {
            Text("Set up my household").font(.headline).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
        .glassEffectID("secondary", in: glass)
    }
}
