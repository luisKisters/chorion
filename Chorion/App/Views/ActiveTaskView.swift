import SwiftUI

struct ActiveTaskView: View {
    @Binding var path: [Route]
    @Environment(Store.self) private var store

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let item = store.aktivesItem, let h = store.handgriff(item.handgriffID) {
                        running(item, h, now: ctx.date)
                    } else {
                        upNext(now: ctx.date)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .background(Palette.screen)
        .backButton("Liste") { path = [.run] }
        .toolbar {
            if let run = store.run {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(run.doneCount) / \(run.items.count)").font(.footnote).foregroundStyle(Palette.t2).monospacedDigit()
                }
            }
        }
        .sensoryFeedback(.success, trigger: store.run?.doneCount ?? 0)
    }

    // MARK: Running

    private func running(_ item: RunItem, _ h: Handgriff, now: Date) -> some View {
        let paused = item.status != .laeuft
        let r = TimerReadout(target: item.ziel, elapsed: item.elapsed(at: now))
        let ringColor: Color = r.mode == .over ? Palette.bad : r.mode == .watch ? Palette.t1 : Palette.good

        return VStack(alignment: .leading, spacing: 0) {
            Pill(text: h.kategorie.rawValue).padding(.top, 6)
            Text(h.name).font(.largeTitle.bold()).lineLimit(2).padding(.top, 10)

            ZStack {
                Circle().stroke(Palette.card2, lineWidth: 12)
                Circle()
                    .trim(from: 0, to: r.frac)
                    .stroke(ringColor, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: r.frac)
                VStack(spacing: 8) {
                    Text(r.big)
                        .font(.system(size: 64, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(r.mode == .over ? Palette.bad : Palette.t1)
                        .contentTransition(.numericText(countsDown: r.mode == .down))
                    Text(paused ? "Pausiert" : r.sub)
                        .font(.subheadline)
                        .foregroundStyle(r.mode == .over && !paused ? Palette.bad : Palette.t2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 200)
                }
            }
            .opacity(paused ? 0.45 : 1)
            .frame(width: 264, height: 264)
            .frame(maxWidth: .infinity)
            .padding(.top, 26)

            HStack {
                Spacer()
                Group {
                    if let z = item.ziel {
                        Text("Letzter Run ") + Text(Fmt.ms(z)).fontWeight(.semibold).foregroundColor(Palette.t1)
                    } else {
                        Text("Noch kein letzter Run")
                    }
                }
                .font(.subheadline).monospacedDigit().foregroundStyle(Palette.t2)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Palette.card, in: Capsule())
                Spacer()
            }
            .padding(.top, 18)

            VStack(spacing: 10) {
                Button { store.toggle() } label: {
                    Label(paused ? "Weiter" : "Pause", systemImage: paused ? "play.fill" : "pause.fill")
                }
                .buttonStyle(.primary)
                Button { store.finish() } label: { Label("Fertig", systemImage: "checkmark") }
                    .buttonStyle(.secondary)
                Button { store.skip() } label: { Label("Überspringen", systemImage: "forward.end.fill") }
                    .buttonStyle(.tertiary)
            }
            .padding(.top, 26)

            HStack(spacing: 8) {
                if store.live.isEnabled {
                    LiveDot(color: paused ? Palette.grey : Palette.good, pulsing: !paused)
                    Text("Live Activity aktiv")
                } else {
                    Text("Live Activities sind in den Einstellungen aus")
                }
            }
            .font(.footnote).foregroundStyle(Palette.t3)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
        }
    }

    // MARK: Nothing running

    @ViewBuilder
    private func upNext(now: Date) -> some View {
        if let run = store.run {
            if let id = run.zuletztErledigt, let done = run.items.first(where: { $0.handgriffID == id && $0.status == .erledigt }),
               let h = store.handgriff(id) {
                let ist = done.elapsed(at: now)
                Card {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Gerade erledigt").font(.footnote).foregroundStyle(Palette.t2)
                        HStack {
                            Text(h.name).lineLimit(1)
                            Spacer()
                            Text(Fmt.ms(ist))
                            if let z = done.ziel { Text(Fmt.delta(ist - z)).foregroundStyle(Palette.delta(ist - z)) }
                        }
                        .fontWeight(.semibold).monospacedDigit()
                    }
                }
                .padding(.top, 28)
            }

            if let next = store.naechstesItem, let h = store.handgriff(next.handgriffID) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Als Nächstes").font(.footnote).foregroundStyle(Palette.t2)
                    Text(h.name).font(.largeTitle.bold()).padding(.top, 10)
                    HStack(spacing: 8) {
                        Pill(text: h.kategorie.rawValue)
                        Text(next.ziel.map { "Ziel \(Fmt.ms($0))" } ?? "Erster Lauf").monospacedDigit()
                    }
                    .font(.footnote).foregroundStyle(Palette.t2).padding(.top, 8)
                    Button { store.start(next.handgriffID) } label: { Label("Starten", systemImage: "play.fill") }
                        .buttonStyle(.primary)
                        .padding(.top, 26)
                }
                .padding(.top, 120)
            } else {
                emptyState("Alle Handgriffe erledigt.", button: "Run beenden") {
                    if let rec = store.endRun() { path = [.summary(rec.id)] }
                }
            }
        } else {
            emptyState("Kein Run aktiv.", button: "Run starten") {
                store.startRun()
                path = [.run]
            }
        }
    }

    private func emptyState(_ text: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 20) {
            Text(text).foregroundStyle(Palette.t2)
            Button(button, action: action).buttonStyle(.primary)
        }
        .padding(.top, 160)
    }
}
