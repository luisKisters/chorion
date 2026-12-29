import ActivityKit
import AppIntents
import Foundation

/// The Live Activity for the chore that is running. One activity per start, also when a whole list runs.
struct ChorionActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var name: String
        /// "Küche" or "Küche, 2 von 6"
        var detail: String
        /// The usual time in seconds. Nil: not enough times yet, so it is a stopwatch.
        var target: Int?
        /// Virtual start: now minus elapsed. Lets the widget tick on its own with `Text(_, style: .timer)`.
        var startedAt: Date
        /// Set while paused: the frozen elapsed seconds.
        var pausedElapsed: Int?
        var isOver: Bool
        /// Set at the end: the measured seconds.
        var finished: Int?

        var endsAt: Date? { target.map { startedAt.addingTimeInterval(TimeInterval($0)) } }
        var isPaused: Bool { pausedElapsed != nil }
    }

    var sessionID: UUID
}

/// Commands the Live Activity buttons send to the app.
enum ChorionCommand { case toggle, finish }

/// The intents run in the app process. The app sets the handler at launch.
@MainActor
enum IntentBridge {
    static var handler: ((ChorionCommand) -> Void)?
}

struct ToggleTimerIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Pause oder Weiter"
    init() {}
    func perform() async throws -> some IntentResult {
        await MainActor.run { IntentBridge.handler?(.toggle) }
        return .result()
    }
}

struct FinishTimerIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Aufgabe fertig"
    init() {}
    func perform() async throws -> some IntentResult {
        await MainActor.run { IntentBridge.handler?(.finish) }
        return .result()
    }
}
