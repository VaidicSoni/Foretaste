import SwiftData
import SwiftUI

struct MainTabView: View {
    /// Set by onboarding when the person chose "Try the demo family".
    @Binding var startWithDemo: Bool
    @State private var selection = TabChoice.scan
    /// Hides the household accessory while a result is open, so it doesn't
    /// cover the verdicts.
    @State private var isShowingResult = false
    @State private var showsWhosEating = false
    /// Starts true: the card is at the top of the Scan screen on launch.
    @State private var isWhosEatingCardVisible = true
    /// Bumped to ask the Scan tab to open the camera (from Siri or Shortcuts).
    @State private var cameraRequest = 0
    private let router = AppRouter.shared
    @Environment(AppModel.self) private var app
    @Query(sort: \Person.sortIndex) private var people: [Person]

    enum TabChoice: Hashable {
        case scan, history, household, about
    }

    private var household: [PersonProfile] { people.map(\.profile) }
    private var hasAnyone: Bool { !people.isEmpty || !app.table.guests.isEmpty }

    var body: some View {
        TabView(selection: $selection) {
            Tab("Scan", systemImage: "camera.viewfinder", value: .scan) {
                ScanHomeView(
                    startWithDemo: $startWithDemo,
                    isShowingResult: $isShowingResult,
                    showsWhosEating: $showsWhosEating,
                    isWhosEatingCardVisible: $isWhosEatingCardVisible,
                    cameraRequest: cameraRequest
                )
            }
            Tab("History", systemImage: "clock.arrow.circlepath", value: .history) {
                HistoryView()
            }
            Tab("Household", systemImage: "person.2", value: .household) {
                HouseholdView()
            }
            Tab("Settings", systemImage: "gearshape", value: .about) {
                SettingsView()
            }
        }
        // The Liquid Glass tab bar shrinks while reading long results,
        // giving the content more room on iPhone.
        // iPad and Mac get a sidebar; iPhone keeps the bottom tab bar.
        .tabViewStyle(.sidebarAdaptable)
        // Only once the home screen's own "Who's eating?" card has scrolled
        // out of view; showing both at once is redundant.
        .tabViewBottomAccessory(
            isEnabled: selection == .scan && !isShowingResult && hasAnyone && !isWhosEatingCardVisible
        ) {
            HouseholdAccessory(people: app.table.people(from: household), summary: app.table.summary(household: household)) {
                showsWhosEating = true
            }
        }
        .sheet(isPresented: $showsWhosEating) {
            WhosEatingView()
        }
        .onChange(of: router.pending, initial: true) { _, destination in
            guard let destination else { return }
            router.pending = nil
            handle(destination)
        }
    }

    /// Opens what Siri, Shortcuts or Spotlight asked for.
    private func handle(_ destination: AppRouter.Destination) {
        switch destination {
        case .scan:
            selection = .scan
            cameraRequest += 1
        case .chooseWhosEating:
            selection = .scan
            showsWhosEating = true
        case .guidedDemo:
            selection = .scan
            startWithDemo = true
        case .history:
            selection = .history
        }
    }
}
