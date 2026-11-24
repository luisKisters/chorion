import ActivityKit
import AppIntents
import Foundation

/// The Live Activity for the task that is running. One activity per run.
struct ChorionActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var taskName: String
        var category: String
        /// Target in seconds (last measured duration). Nil on the first run of a task: stopwatch.
        var target: Int?
        /// Virtual start: now minus elapsed. Lets the widget tick on its own with `Text(_, style: .timer)`.
        var startedAt: Date
        /// Set while paused: the frozen elapsed seconds.
        var pausedElapsed: Int?
        var isOver: Bool
        var progress: String

        var endsAt: Date? { target.map { startedAt.addingTimeInterval(TimeInterval($0)) } }
        var isPaused: Bool { pausedElapsed != nil }
    }

    var runID: UUID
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
    static var title: LocalizedStringResource = "Handgriff fertig"
    init() {}
    func perform() async throws -> some IntentResult {
        await MainActor.run { IntentBridge.handler?(.finish) }
        return .result()
    }
}
