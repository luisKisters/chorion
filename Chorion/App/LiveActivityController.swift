import ActivityKit
import Foundation

/// Keeps one Live Activity in step with the timer.
@MainActor
final class LiveActivityController {
    private typealias State = ChorionActivityAttributes.ContentState
    private var activity: Activity<ChorionActivityAttributes>?
    private var crossTask: Task<Void, Never>?
    /// Updates go out one after the other. Otherwise an old state can arrive last and stay on the lock screen.
    private var queue: Task<Void, Never>?
    /// Called when the countdown passes zero, so the activity changes to over time.
    var resync: (() -> Void)?

    func sync(session: Session?, name: String?, list: String?) {
        crossTask?.cancel()
        crossTask = nil
        guard let s = session, let name else { return end(nil) }
        let now = Date.now, e = s.elapsed(at: now)
        var state = State(name: name, detail: [list, s.position].compactMap { $0 }.joined(separator: ", "), target: s.goal,
                          startedAt: now.addingTimeInterval(-TimeInterval(e)), pausedElapsed: s.isPaused ? e : nil,
                          isOver: s.goal.map { e > $0 } ?? false)
        guard s.phase == .running else {
            // The result stays on the lock screen for a short time.
            state.pausedElapsed = nil
            state.finished = s.results.last?.seconds
            return end(state.finished == nil ? nil : state)
        }

        let content = ActivityContent(state: state, staleDate: nil)
        if let current = activity ?? Activity<ChorionActivityAttributes>.activities.first(where: { $0.attributes.sessionID == s.id }),
           current.attributes.sessionID == s.id, current.activityState == .active {
            activity = current
            enqueue { await current.update(content) }
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            end(nil)
            activity = try? Activity.request(attributes: .init(sessionID: s.id), content: content, pushType: nil)
        }

        if !s.isPaused, let goal = s.goal, e <= goal {
            crossTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(Double(goal - e) + 1.05))
                guard !Task.isCancelled else { return }
                self?.resync?()
            }
        }
    }

    private func enqueue(_ work: @escaping @Sendable () async -> Void) {
        let before = queue
        queue = Task { await before?.value; await work() }
    }

    private func end(_ last: State?) {
        for a in Activity<ChorionActivityAttributes>.activities {
            let final = last.map { ActivityContent(state: $0, staleDate: nil) }
            enqueue { await a.end(final, dismissalPolicy: last == nil ? .immediate : .after(.now.addingTimeInterval(60))) }
        }
        activity = nil
    }
}
