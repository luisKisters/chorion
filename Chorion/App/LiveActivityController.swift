import ActivityKit
import Foundation

/// Keeps one Live Activity in step with the running task.
@MainActor
final class LiveActivityController {
    private var activity: Activity<ChorionActivityAttributes>?
    private var crossTask: Task<Void, Never>?
    /// Called when the countdown passes zero, so the activity turns red with a minus sign.
    var resync: (() -> Void)?

    var isEnabled: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    func sync(run: Run?, lookup: (UUID) -> Handgriff?) {
        crossTask?.cancel()
        crossTask = nil
        guard let run, let id = run.aktivID,
              let item = run.items.first(where: { $0.handgriffID == id }),
              let h = lookup(id) else {
            endAll()
            return
        }

        let now = Date.now
        let e = item.elapsed(at: now)
        let paused = item.status != .laeuft
        let state = ChorionActivityAttributes.ContentState(
            taskName: h.name,
            category: h.kategorie.rawValue,
            target: item.ziel,
            startedAt: now.addingTimeInterval(-TimeInterval(e)),
            pausedElapsed: paused ? e : nil,
            isOver: item.ziel.map { e > $0 } ?? false,
            progress: "\(run.doneCount) / \(run.items.count)"
        )
        let content = ActivityContent(state: state, staleDate: nil)

        if let current = activity ?? Activity<ChorionActivityAttributes>.activities.first(where: { $0.attributes.runID == run.id }),
           current.activityState == .active {
            activity = current
            Task { await current.update(content) }
        } else if isEnabled {
            endAll()
            activity = try? Activity.request(attributes: .init(runID: run.id), content: content, pushType: nil)
        }

        if !paused, let t = item.ziel, e < t {
            let wait = Double(t - e) + 0.3
            crossTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                self?.resync?()
            }
        }
    }

    private func endAll() {
        for a in Activity<ChorionActivityAttributes>.activities {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
        activity = nil
    }
}
