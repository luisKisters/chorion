import SwiftUI

struct SummaryView: View {
    @Binding var path: [Route]
    var recordID: UUID
    @Environment(Store.self) private var store

    var body: some View {
        let rec = store.records.first { $0.id == recordID } ?? store.lastRecord
        ScrollView {
            if let rec { content(rec).padding(.horizontal, 20).padding(.bottom, 20) }
        }
        .scrollIndicators(.hidden)
        .background(Palette.screen)
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 10) {
                Button("Fertig") { path = [] }.buttonStyle(.secondary)
                Button("Nochmal") {
                    store.startRun()
                    path = [.run]
                }
                .buttonStyle(.primary)
            }
            .padding(.horizontal, 20).padding(.top, 16)
            .background(LinearGradient(colors: [.clear, Palette.screen], startPoint: .top, endPoint: .init(x: 0.5, y: 0.3)))
        }
    }

    private func content(_ rec: RunRecord) -> some View {
        let timed = rec.items.filter { $0.ziel != nil }
        let rel: (RunRecord.Eintrag) -> Double = { Double($0.ist - $0.ziel!) / Double($0.ziel!) }
        let fastest = timed.min { rel($0) < rel($1) }
        let slowest = timed.filter { $0.ist > $0.ziel! }.max { rel($0) < rel($1) }
        let maxValue = max(1, rec.items.map { max($0.ziel ?? 0, $0.ist) }.max() ?? 1)

        return VStack(alignment: .leading, spacing: 0) {
            Text(Fmt.day(rec.datum)).font(.footnote).foregroundStyle(Palette.t2).padding(.top, 14)
            Text("Gesamtzeit").font(.footnote).foregroundStyle(Palette.t2).padding(.top, 20)
            Text(Fmt.ms(rec.gesamt)).font(.system(size: 64, weight: .bold)).monospacedDigit().padding(.top, 6)
            Text("\(Fmt.ms(rec.delta)) \(rec.delta <= 0 ? "schneller" : "langsamer") als der letzte Run")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Palette.delta(rec.delta))
                .padding(.top, 10)

            HStack(spacing: 10) {
                highlight("Schnellster", icon: "bolt.fill", fastest, none: "Keine Zielzeit")
                highlight("Langsamster", icon: "clock", slowest, none: "Alles im Ziel")
            }
            .padding(.top, 24)

            SectionHeader(title: "\(rec.items.count) Handgriffe") {
                Text("weiß = Zielzeit").font(.footnote).foregroundStyle(Palette.t2)
            }

            if rec.items.isEmpty {
                Card { Text("Kein Handgriff erledigt.").foregroundStyle(Palette.t2).frame(maxWidth: .infinity) }
            } else {
                InsetGroup {
                    ForEach(rec.items) { e in row(e, max: maxValue) }
                }
            }
        }
    }

    private func highlight(_ label: String, icon: String, _ e: RunRecord.Eintrag?, none: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(label, systemImage: icon).font(.footnote).foregroundStyle(Palette.t2)
            if let e, let d = e.delta {
                Text(e.name).fontWeight(.semibold).lineLimit(1).padding(.top, 8)
                Text(Fmt.delta(d)).font(.subheadline.weight(.semibold)).monospacedDigit()
                    .foregroundStyle(Palette.delta(d)).padding(.top, 2)
            } else {
                Text(none).fontWeight(.semibold).foregroundStyle(Palette.t3).padding(.top, 8)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: Palette.cardRadius, style: .continuous))
    }

    private func row(_ e: RunRecord.Eintrag, max maxValue: Int) -> some View {
        let color: Color = e.delta.map(Palette.delta) ?? Palette.grey
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(e.name).lineLimit(1)
                Spacer()
                Text(e.delta.map(Fmt.delta) ?? "neu")
                    .font(.subheadline.weight(.semibold)).monospacedDigit()
                    .foregroundStyle(e.delta == nil ? Palette.t3 : color)
            }
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.card2)
                    Capsule().fill(color).frame(width: w * CGFloat(e.ist) / CGFloat(maxValue))
                    if let z = e.ziel {
                        RoundedRectangle(cornerRadius: 1).fill(Palette.t1)
                            .frame(width: 2, height: 12)
                            .offset(x: w * CGFloat(z) / CGFloat(maxValue) - 1)
                    }
                }
            }
            .frame(height: 6)
            .padding(.top, 10).padding(.bottom, 6)
            Text((e.ziel.map { "Ziel \(Fmt.ms($0)) · " } ?? "") + "Ist \(Fmt.ms(e.ist))")
                .font(.footnote).monospacedDigit().foregroundStyle(Palette.t2)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}
