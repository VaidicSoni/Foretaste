import Observation

/// Requests from outside the app's own UI (Siri, Shortcuts, Spotlight, the
/// Action button) to open a particular screen. The UI watches `pending` and
/// clears it once handled.
@Observable
@MainActor
final class AppRouter {
    enum Destination: Equatable {
        case scan
        case chooseWhosEating
        case guidedDemo
        case history
    }

    static let shared = AppRouter()

    var pending: Destination?

    func open(_ destination: Destination) {
        pending = destination
    }
}
