import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct ChorionWidgetBundle: WidgetBundle {
    var body: some Widget { ChorionLiveActivity() }
}

struct ChorionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ChorionActivityAttributes.self) { ctx in
            LockScreenView(state: ctx.state)
                .activityBackgroundTint(Palette.card.opacity(0.72))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { ctx in
            let s = ctx.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        AppIcon(size: 30)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(s.taskName).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text(s.category).font(.caption).foregroundStyle(Palette.t2)
                        }
                    }
                    .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    TimerText(state: s).font(.title2.weight(.semibold)).padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 10) {
                        Progress(state: s)
                        Buttons(state: s)
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Ring(state: s).frame(width: 20, height: 20)
            } compactTrailing: {
                TimerText(state: s).font(.subheadline.weight(.semibold)).frame(maxWidth: 58)
            } minimal: {
                Ring(state: s).frame(width: 20, height: 20)
            }
            .keylineTint(color(s))
        }
    }
}

private func color(_ s: ChorionActivityAttributes.ContentState) -> Color {
    s.isOver ? Palette.bad : s.target == nil ? Palette.t1 : Palette.good
}

private struct LockScreenView: View {
    var state: ChorionActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                AppIcon(size: 30)
                VStack(alignment: .leading, spacing: 0) {
                    Text(state.taskName).font(.callout.weight(.semibold)).lineLimit(1)
                    Text(state.category + (state.isPaused ? " · Pausiert" : "")).font(.footnote).foregroundStyle(Palette.t2)
                }
                Spacer(minLength: 8)
                TimerText(state: state).font(.system(size: 34, weight: .semibold))
            }
            Progress(state: state).padding(.top, 12)
            Buttons(state: state).padding(.top, 12)
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 12)
        .foregroundStyle(Palette.t1)
    }
}

private struct AppIcon: View {
    var size: CGFloat
    var body: some View {
        Image(systemName: "checkmark")
            .font(.system(size: size * 0.5, weight: .heavy))
            .foregroundStyle(.black)
            .frame(width: size, height: size)
            .background(Palette.good, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}

/// Ticks on its own. `.timer` style counts down to the end and then up past it,
/// so the time keeps running into the minus even while the app sleeps.
private struct TimerText: View {
    var state: ChorionActivityAttributes.ContentState

    var body: some View {
        SwiftUI.Group {
            if let paused = state.pausedElapsed {
                Text(staticLabel(paused))
            } else if let end = state.endsAt {
                if state.isOver {
                    Text(Fmt.minus) + Text(end, style: .timer)
                } else {
                    Text(end, style: .timer)
                }
            } else {
                Text(state.startedAt, style: .timer)
            }
        }
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
        .foregroundStyle(color(state))
        .opacity(state.isPaused ? 0.6 : 1)
    }

    private func staticLabel(_ e: Int) -> String {
        guard let t = state.target else { return Fmt.mmss(e) }
        return e <= t ? Fmt.mmss(t - e) : Fmt.minus + Fmt.mmss(e - t)
    }
}

private struct Progress: View {
    var state: ChorionActivityAttributes.ContentState

    var body: some View {
        VStack(spacing: 6) {
            if let end = state.endsAt {
                SwiftUI.Group {
                    if let p = state.pausedElapsed, let t = state.target {
                        ProgressView(value: min(1, Double(p) / Double(t)))
                    } else if state.isOver {
                        ProgressView(value: 1)
                    } else {
                        ProgressView(timerInterval: state.startedAt...end, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                    }
                }
                .progressViewStyle(.linear)
                .tint(color(state))
                HStack {
                    Text(Fmt.hhmm(state.startedAt))
                    Spacer()
                    Text(Fmt.hhmm(end))
                }
                .font(.caption).foregroundStyle(Palette.t2)
            } else {
                HStack {
                    Text("seit \(Fmt.hhmm(state.startedAt))")
                    Spacer()
                    Text("Erster Lauf")
                }
                .font(.caption).foregroundStyle(Palette.t2)
            }
        }
    }
}

private struct Buttons: View {
    var state: ChorionActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 8) {
            Button(intent: ToggleTimerIntent()) {
                Label(state.isPaused ? "Weiter" : "Pause", systemImage: state.isPaused ? "play.fill" : "pause.fill")
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .tint(.white.opacity(0.14))
            .foregroundStyle(Palette.t1)
            Button(intent: FinishTimerIntent()) {
                Label("Fertig", systemImage: "checkmark")
                    .frame(maxWidth: .infinity, minHeight: 36)
            }
            .tint(Palette.good)
            .foregroundStyle(.black)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: 12))
        .font(.subheadline.weight(.semibold))
    }
}

private struct Ring: View {
    var state: ChorionActivityAttributes.ContentState

    var body: some View {
        SwiftUI.Group {
            if let end = state.endsAt, !state.isOver, !state.isPaused {
                ProgressView(timerInterval: state.startedAt...end, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
            } else if let p = state.pausedElapsed, let t = state.target, p <= t {
                ProgressView(value: Double(t - p) / Double(t)) { EmptyView() }
            } else {
                ProgressView(value: 1) { EmptyView() }
            }
        }
        .progressViewStyle(.circular)
        .tint(color(state))
    }
}

#Preview("Lock screen", as: .content, using: ChorionActivityAttributes(runID: UUID())) {
    ChorionLiveActivity()
} contentStates: {
    ChorionActivityAttributes.ContentState(taskName: "Herd", category: "Putzen", target: 581,
                                          startedAt: .now.addingTimeInterval(-560), pausedElapsed: nil, isOver: false, progress: "3 / 8")
}
