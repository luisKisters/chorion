import SwiftUI

struct HomeView: View {
    @Binding var path: [Route]
    @Environment(Store.self) private var store
    @State private var editing = false
    @State private var adding = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Chorion").font(.largeTitle.bold()).padding(.top, 14)
                Text("Küche").foregroundStyle(Palette.t2).padding(.top, 2)

                if store.run != nil { runningBanner.padding(.top, 20) }

                if let rec = store.lastRecord {
                    lastRunCard(rec).padding(.top, store.run == nil ? 20 : 10)
                }

                Button {
                    store.startRun()
                    path = [.run]
                } label: {
                    Label("Run starten", systemImage: "play.fill")
                }
                .buttonStyle(.primary)
                .padding(.top, 16)

                SectionHeader(title: "\(store.handgriffe.count) Handgriffe") {
                    Button(editing ? "Fertig" : "Liste bearbeiten") {
                        withAnimation(.snappy) { editing.toggle() }
                    }
                    .font(.subheadline).foregroundStyle(Palette.t1)
                }
                .padding(.bottom, -14)

                ForEach(store.grouped(store.handgriffe) { $0.kategorie }, id: \.0) { kat, list in
                    SectionHeader(kat.rawValue)
                    InsetGroup {
                        ForEach(list) { h in row(h) }
                    }
                }

                if editing {
                    Button { adding = true } label: { Label("Handgriff", systemImage: "plus") }
                        .buttonStyle(.secondary)
                        .padding(.top, 12)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(Palette.screen)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $adding) {
            AddHandgriffSheet { name, kat in store.add(name: name, kategorie: kat, toRun: false) }
        }
    }

    private var runningBanner: some View {
        Button { path = [.run] } label: {
            HStack(spacing: 10) {
                LiveDot(color: store.aktivesItem?.status == .pausiert ? Palette.grey : Palette.good,
                        pulsing: store.aktivesItem?.status == .laeuft)
                Text("Run läuft")
                Spacer()
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    Text(Fmt.ms(store.run?.total(at: ctx.date) ?? 0)).monospacedDigit()
                }
                .foregroundStyle(Palette.t2)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Palette.t2)
            }
            .foregroundStyle(Palette.t1)
            .padding(16)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: Palette.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func lastRunCard(_ rec: RunRecord) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                Text("Letzter Run · \(Fmt.day(rec.datum))").font(.footnote).foregroundStyle(Palette.t2)
                Text(Fmt.ms(rec.gesamt))
                    .font(.system(size: 44, weight: .bold)).monospacedDigit()
                    .padding(.top, 6).padding(.bottom, 4)
                HStack(spacing: 4) {
                    Image(systemName: rec.delta <= 0 ? "arrow.down" : "arrow.up")
                    Text("\(Fmt.ms(rec.delta)) \(rec.delta <= 0 ? "schneller" : "langsamer") als davor")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.delta(rec.delta))
            }
        }
    }

    private func row(_ h: Handgriff) -> some View {
        HStack(spacing: 12) {
            if editing {
                Button { withAnimation(.snappy) { store.delete(h.id) } } label: {
                    Image(systemName: "minus.circle.fill").font(.title3)
                        .symbolRenderingMode(.palette).foregroundStyle(.white, Palette.bad)
                }
                .transition(.move(edge: .leading).combined(with: .opacity))
            }
            Text(h.name).lineLimit(1)
            Spacer()
            Text(h.letzteDauer.map(Fmt.ms) ?? "neu")
                .font(.subheadline).monospacedDigit()
                .foregroundStyle(h.letzteDauer == nil ? Palette.t3 : Palette.t2)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
    }
}
