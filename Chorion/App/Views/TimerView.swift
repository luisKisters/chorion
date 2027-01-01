import SwiftUI

/// The full screen of the timer: running, the result of one chore, or the end of a list.
struct TimerView: View {
    @Environment(Store.self) private var store

    var body: some View {
        ZStack {
            Palette.screen.ignoresSafeArea()
            if let s = store.session {
                switch s.phase {
                case .running: RunningView(session: s)
                case .result: ResultView(session: s)
                case .summary: SummaryView(session: s)
                }
            }
        }
    }
}

/// Large digits that never wrap.
private struct BigTime: View {
    var text: String
    var body: some View {
        Text(text).font(.system(size: 92, weight: .semibold)).tracking(-2.5).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.5)
    }
}

private struct RunningView: View {
    var session: Session
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        Ticking(session: session) { r in
            let over = r.mode == .over
            ZStack(alignment: .bottom) {
                GeometryReader { g in
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        Rectangle().fill(over ? Palette.hotDeep : Palette.mintDeep)
                            .overlay(alignment: .top) { if !over { Rectangle().fill(Palette.mint).frame(height: 4) } }
                            .frame(height: g.size.height * r.level)
                            .opacity(session.isPaused ? 0.5 : 1)
                    }
                    .animation(still ? nil : .linear(duration: 1), value: r.level)
                }
                .ignoresSafeArea()
                VStack(spacing: 0) {
                    ZStack {
                        Text(session.position ?? "").monospacedDigit()
                        HStack { CircleButton("Verkleinern", "chevron.down", fill: Palette.overlay) { router.closeTimer() }; Spacer() }
                    }
                    .frame(height: Layout.circle)
                    .padding(.top, 4)
                    VStack(spacing: 0) {
                        Text(store.chore(session.choreID)?.name ?? "").font(.largeTitle.bold()).multilineTextAlignment(.center).padding(.top, 12)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 12)
                        BigTime(text: r.text)
                        Text(sub(r)).font(.subheadline).foregroundStyle(Palette.onLevel).monospacedDigit().padding(.top, 8)
                        Spacer(minLength: 12)
                    }
                    .id(session.choreID)
                    .transition(still ? .opacity : .asymmetric(insertion: .offset(y: 16).combined(with: .opacity), removal: .identity))
                    if let n = store.note { NoteView(note: n) }
                    HStack(spacing: 12) {
                        CircleButton(session.isPaused ? "Weiter" : "Pause", session.isPaused ? "play.fill" : "pause.fill", size: Layout.button, fill: Palette.overlay) { store.toggle() }
                        Button { withAnimation(.smooth(duration: 0.35)) { store.finish() } } label: { Label("Fertig", systemImage: "checkmark") }.buttonStyle(.wide)
                        CircleButton(session.isRound ? "Überspringen" : "Abbrechen", session.isRound ? "forward.end.fill" : "xmark", size: Layout.button, fill: Palette.overlay) {
                            withAnimation(.smooth(duration: 0.35)) { store.skip() }
                            if store.session == nil { router.closeTimer() }
                        }
                    }
                }
                .padding(.horizontal, Layout.gutter).padding(.bottom, 8)
            }
        }
        .sensoryFeedback(.success, trigger: session.results.count)
    }

    private func sub(_ r: Readout) -> String {
        if session.isPaused { return "Pausiert" }
        if let g = session.goal { return "\(Fmt.ms(g)) üblich" }
        let n = store.timesUntilCountdown(session.choreID)
        return n <= 1 ? "Ab dem nächsten Mal mit Countdown" : "Noch \(n) Mal, dann mit Countdown"
    }
}

/// "Herd putzen, 9:58" for 6 seconds, while the next chore already runs.
private struct NoteView: View {
    var note: Store.Note
    @Environment(Store.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.mint)
            VStack(alignment: .leading, spacing: 0) {
                Text(note.result.name).lineLimit(1)
                Text("\(Fmt.ms(note.result.seconds)), \(note.result.against(store, short: true))").font(.subheadline).foregroundStyle(Palette.onLevel).monospacedDigit().lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { withAnimation(.smooth(duration: 0.35)) { store.undoFinish() } } label: {
                Text("Zurück").font(.subheadline.weight(.semibold)).padding(.horizontal, 14).frame(height: 36).background(Palette.overlay, in: Capsule())
                    .contentShape(Capsule().inset(by: -4))
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 20).padding(.trailing, 12)
        .frame(minHeight: Layout.row)
        .background(.black.opacity(0.42), in: Capsule())
        .padding(.bottom, 16)
        .transition(.opacity)
        .task(id: note.until) {
            try? await Task.sleep(for: .seconds(max(0, note.until.timeIntervalSinceNow)))
            guard !Task.isCancelled, store.note == note else { return }
            withAnimation { store.dropNote() }
        }
    }
}

@MainActor
extension Session.Result {
    /// "41 Sekunden schneller als üblich"
    func against(_ store: Store, short: Bool = false) -> String {
        guard let goal else {
            let n = store.times(choreID).count
            return (short ? "zum " : "Zum ") + (n < 2 ? "ersten" : "\(n).") + " Mal gemessen"
        }
        let d = seconds - goal
        if abs(d) < 5 { return short ? "genau wie üblich" : "Genau wie üblich" }
        return (abs(d) < 60 ? "\(abs(d)) Sekunden" : "\(Fmt.ms(d)) Min") + (d < 0 ? " schneller" : " langsamer") + (short ? "" : " als üblich")
    }
}

private struct OkMark: View {
    var body: some View {
        Image(systemName: "checkmark").font(.system(size: 26, weight: .semibold)).foregroundStyle(.black)
            .frame(width: 64, height: 64).background(Palette.mint, in: Circle()).padding(.bottom, 20)
            .accessibilityHidden(true)
    }
}

private struct ResultView: View {
    var session: Session
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            if let r = session.results.last {
                OkMark()
                Text(r.name).font(.largeTitle.bold()).multilineTextAlignment(.center)
                BigTime(text: Fmt.ms(r.seconds)).padding(.top, 20)
                Text(r.against(store)).font(.subheadline).foregroundStyle(Palette.fg2).monospacedDigit().padding(.top, 8)
            }
            Spacer()
            if let n = store.next {
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Als Nächstes").font(.subheadline).foregroundStyle(Palette.fg2)
                        Text(n.name).fontWeight(.semibold)
                    }
                    Spacer()
                    Text(Fmt.min(store.usual(n.id))).monospacedDigit()
                }
                .padding(.horizontal, 20).padding(.vertical, 16)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: Layout.radius, style: .continuous))
                .padding(.bottom, 12)
                Button("Zur Liste", action: leave).buttonStyle(.wideSecond).padding(.bottom, 8)
                Button { withAnimation(.smooth(duration: 0.35)) { store.startNext() } } label: { Label("Starten", systemImage: "play.fill") }.buttonStyle(.wide)
            } else {
                Button("Zur Liste", action: leave).buttonStyle(.wide)
            }
        }
        .padding(.horizontal, Layout.gutter).padding(.bottom, 8)
    }

    private func leave() { router.closeTimer(); store.leave() }
}

private struct SummaryView: View {
    var session: Session
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        let ended = store.endedList, name = store.list(session.listID)?.name ?? ended?.name
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    OkMark().padding(.top, 32)
                    Text(name.map { "\($0) fertig" } ?? "Alles fertig").font(.largeTitle.bold()).multilineTextAlignment(.center)
                    Text("\(Fmt.count(session.results.count, "Aufgabe", "Aufgaben")) in \(Fmt.dur(session.results.map(\.seconds).reduce(0, +)))")
                        .font(.subheadline).foregroundStyle(Palette.fg2).monospacedDigit().padding(.top, 8).padding(.bottom, 24)
                    CardStack(data: session.results) { r in
                        HStack(spacing: 12) {
                            Text(r.name).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                            Text(r.goal.map { Fmt.delta(r.seconds - $0) } ?? "neu").font(.subheadline).foregroundStyle(Palette.fg2)
                            Text(Fmt.ms(r.seconds)).frame(minWidth: 50, alignment: .trailing)
                        }
                        .monospacedDigit()
                        .padding(.horizontal, Layout.pad)
                        .frame(minHeight: 56)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 8) {
                if ended != nil {
                    Text("Die Liste verschwindet jetzt. Deine Zeiten bleiben in der Statistik.")
                        .font(.subheadline).foregroundStyle(Palette.fg2).multilineTextAlignment(.center).padding(.horizontal, 24).padding(.bottom, 8)
                    Button("Für nächstes Mal behalten") { leave(keep: true) }.buttonStyle(.wideSecond)
                }
                Button("Fertig") { leave(keep: false) }.buttonStyle(.wide)
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, Layout.gutter).padding(.bottom, 8)
    }

    private func leave(keep: Bool) {
        if !keep, let l = store.endedList, router.path.contains(l.id) { router.path = [] }
        router.closeTimer()
        store.leave(keepList: keep)
    }
}
