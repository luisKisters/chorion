import SwiftUI

struct RunListView: View {
    @Binding var path: [Route]
    @Environment(Store.self) private var store
    @State private var adding = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            content(now: ctx.date)
        }
        .background(Palette.screen)
        .backButton("Home") { path = [] }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .sheet(isPresented: $adding) {
            AddHandgriffSheet { name, kat in store.add(name: name, kategorie: kat, toRun: true) }
        }
        .sensoryFeedback(.success, trigger: store.run?.doneCount ?? 0)
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        if let run = store.run {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .lastTextBaseline) {
                        (Text("\(run.doneCount) ") + Text("/ \(run.items.count)").foregroundStyle(Palette.t3) + Text(" erledigt"))
                            .font(.system(size: 30, weight: .bold))
                        Spacer()
                        VStack(alignment: .trailing, spacing: 0) {
                            Text("Gesamt").font(.footnote).foregroundStyle(Palette.t2)
                            Text(Fmt.ms(run.total(at: now))).font(.system(size: 30, weight: .bold)).monospacedDigit()
                        }
                    }
                    .padding(.top, 6)

                    HStack(spacing: 4) {
                        ForEach(run.items) { item in
                            Capsule().fill(segColor(item, active: run.aktivID)).frame(height: 4)
                        }
                    }
                    .padding(.top, 14)

                    ForEach(store.grouped(run.items) { store.handgriff($0.handgriffID)?.kategorie }, id: \.0) { kat, items in
                        SectionHeader(kat.rawValue)
                        InsetGroup {
                            ForEach(items) { item in row(item, active: run.aktivID == item.handgriffID, now: now) }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        } else {
            VStack(spacing: 20) {
                Text("Kein Run aktiv.").foregroundStyle(Palette.t2)
                Button { store.startRun() } label: { Label("Run starten", systemImage: "play.fill") }
                    .buttonStyle(.primary)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var bottomBar: some View {
        if store.run != nil {
            HStack(spacing: 10) {
                Button { adding = true } label: { Label("Handgriff", systemImage: "plus") }
                    .buttonStyle(.secondary)
                Button("Run beenden") {
                    if let rec = store.endRun() { path = [.summary(rec.id)] }
                }
                .buttonStyle(.primary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .background(LinearGradient(colors: [.clear, Palette.screen], startPoint: .top, endPoint: .init(x: 0.5, y: 0.3)))
        }
    }

    private func segColor(_ item: RunItem, active: UUID?) -> Color {
        switch item.status {
        case .erledigt: return Palette.good
        case .uebersprungen: return Palette.grey
        default: return item.handgriffID == active ? Palette.t1 : Palette.card2
        }
    }

    private func row(_ item: RunItem, active: Bool, now: Date) -> some View {
        let h = store.handgriff(item.handgriffID)
        return HStack(spacing: 12) {
            Button { tapCheck(item, active: active) } label: { check(item) }
                .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(h?.name ?? "").lineLimit(1)
                    .foregroundStyle(item.isClosed ? Palette.t3 : Palette.t1)
                HStack(spacing: 8) {
                    Pill(text: h?.kategorie.rawValue ?? "")
                    Text(item.ziel.map { "Ziel \(Fmt.ms($0))" } ?? "Erster Lauf").monospacedDigit()
                }
                .font(.footnote).foregroundStyle(Palette.t2)
            }
            Spacer(minLength: 8)
            status(item, active: active, now: now)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .frame(minHeight: 52)
        .background(active ? Palette.card2 : .clear)
        .contentShape(Rectangle())
        .onTapGesture { open(item) }
    }

    @ViewBuilder
    private func check(_ item: RunItem) -> some View {
        switch item.status {
        case .erledigt:
            Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(.black)
                .frame(width: 26, height: 26).background(Palette.good, in: Circle())
        case .uebersprungen:
            Circle().strokeBorder(Palette.t3, style: StrokeStyle(lineWidth: 2, dash: [3, 3])).frame(width: 26, height: 26)
        default:
            Circle().strokeBorder(Palette.t3, lineWidth: 2).frame(width: 26, height: 26)
        }
    }

    @ViewBuilder
    private func status(_ item: RunItem, active: Bool, now: Date) -> some View {
        switch item.status {
        case .erledigt:
            let ist = item.elapsed(at: now)
            VStack(alignment: .trailing, spacing: 2) {
                Text(Fmt.ms(ist)).font(.subheadline).foregroundStyle(Palette.t2)
                if let z = item.ziel {
                    Text(Fmt.delta(ist - z)).font(.footnote.weight(.semibold)).foregroundStyle(Palette.delta(ist - z))
                } else {
                    Text("erster Lauf").font(.footnote).foregroundStyle(Palette.t3)
                }
            }
            .monospacedDigit()
        case .uebersprungen:
            Text("Übersprungen").font(.subheadline).foregroundStyle(Palette.t3)
        case .laeuft where active:
            let r = TimerReadout(target: item.ziel, elapsed: item.elapsed(at: now))
            HStack(spacing: 8) {
                LiveDot(color: r.mode == .over ? Palette.bad : Palette.good)
                Text(r.row).monospacedDigit()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(r.mode == .over ? Palette.bad : Palette.t1)
        case .pausiert:
            Text(active ? "Pausiert" : "Pausiert \(Fmt.ms(item.elapsed(at: now)))")
                .font(.subheadline).monospacedDigit().foregroundStyle(Palette.t2)
        default:
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Palette.t3)
        }
    }

    private func open(_ item: RunItem) {
        guard !item.isClosed else { return }
        if store.run?.aktivID != item.handgriffID { store.start(item.handgriffID) }
        path.append(.active)
    }

    private func tapCheck(_ item: RunItem, active: Bool) {
        if active { store.finish() }
        else if item.isClosed { store.reopen(item.handgriffID) }
        else { open(item) }
    }
}
