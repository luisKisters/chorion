import SwiftUI

struct StatsView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @State private var period = Period.days
    @State private var selected: Int?

    enum Period: String, CaseIterable, Identifiable {
        case days = "7 Tage", month = "4 Wochen", quarter = "12 Wochen"
        var id: Self { self }
        var count: Int { self == .days ? 7 : self == .month ? 4 : 12 }
        /// Days per bar.
        var size: Int { self == .days ? 1 : 7 }
        var words: String { "\(count) " + (size == 1 ? "Tagen" : "Wochen") }
    }

    /// One bar: `index` 0 is today or the last 7 days.
    struct Bucket: Identifiable {
        var index: Int, seconds = 0, times = 0
        var id: Int { index }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if store.entries.isEmpty { empty } else { filled }
                }
                .padding(.horizontal, Layout.gutter).padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .background(Palette.screen)
            .safeAreaInset(edge: .bottom) { MiniTimer() }
            .navigationTitle("Statistik")
            .toolbarTitleDisplayMode(.inlineLarge)
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Noch keine Zeiten").font(.title2.weight(.semibold))
            Text("Nach der ersten Aufgabe siehst du hier, wie lange du wirklich brauchst.").font(.subheadline).foregroundStyle(Palette.fg2)
            Button("Zu den Listen") { router.tab = .lists }.buttonStyle(.wide).padding(.top, 14)
        }
        .padding(20)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: Layout.radius, style: .continuous))
    }

    @ViewBuilder private var filled: some View {
        let (now, before) = totals, sum = now.map(\.seconds).reduce(0, +), pick = now.first { $0.index == selected }
        Picker("Zeitraum", selection: $period) { ForEach(Period.allCases) { Text($0.rawValue).tag($0) } }
            .pickerStyle(.segmented)
            .onChange(of: period) { selected = nil }
            .padding(.bottom, 20)
        Text(Fmt.dur(pick?.seconds ?? sum)).font(.largeTitle.weight(.semibold)).monospacedDigit()
        Text(pick.map { "\(name($0.index)), \(Fmt.count($0.times, "Aufgabe", "Aufgaben"))" }
            ?? (before == 0 ? "in den letzten \(period.words)" : "\(Fmt.dur(abs(sum - before))) \(sum < before ? "weniger" : "mehr") als in den \(period.words) davor"))
            .font(.subheadline).foregroundStyle(Palette.fg2).monospacedDigit()
        BarChart(bars: now, label: label, name: name, selected: $selected).padding(.top, 20)

        let chores = store.chores.filter { !store.isTemporary($0) && store.usual($0.id) != nil }.sorted { store.usual($0.id)! > store.usual($1.id)! }
        if !chores.isEmpty {
            SectionTitle("So lange dauert es wirklich").padding(.top, 32).padding(.bottom, 4)
            CardStack(data: chores) { c in
                Button { router.sheet = .chore(c.id) } label: {
                    HStack(spacing: 12) {
                        Text(c.name).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        Sparkline(values: store.times(c.id).prefix(10).reversed().map(\.seconds)).frame(width: 52, height: 28).accessibilityHidden(true)
                        Text(Fmt.min(store.usual(c.id))).monospacedDigit().frame(minWidth: 56, alignment: .trailing)
                    }
                    .padding(.horizontal, Layout.pad)
                    .frame(minHeight: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// The bars of the period, oldest first, and the seconds of the period before.
    private var totals: ([Bucket], Int) {
        let cal = Calendar.current
        var b = (0..<period.count).map { Bucket(index: $0) }, before = 0
        for e in store.entries {
            let d = cal.dateComponents([.day], from: cal.startOfDay(for: e.date), to: store.today).day ?? 0, i = d / period.size
            // From a time when the clock of the phone was ahead.
            if d < 0 { continue }
            if i < period.count { b[i].seconds += e.seconds; b[i].times += 1 } else if i < 2 * period.count { before += e.seconds }
        }
        return (b.reversed(), before)
    }

    private func date(_ daysAgo: Int) -> Date { Calendar.current.date(byAdding: .day, value: -daysAgo, to: store.today)! }
    private func label(_ i: Int) -> String { period.size == 1 ? Fmt.weekday(date(i)) : Fmt.short(date(i * 7 + 6)) }
    private func name(_ i: Int) -> String { period.size == 1 ? Fmt.day(date(i)) : "\(Fmt.dayMonth(date(i * 7 + 6))) bis \(Fmt.dayMonth(date(i * 7)))" }
}

private struct BarChart: View {
    var bars: [StatsView.Bucket]
    var label: (Int) -> String
    var name: (Int) -> String
    @Binding var selected: Int?
    private let height: CGFloat = 136

    var body: some View {
        let most = Double(bars.map(\.seconds).max() ?? 0) / 60
        let step = [5, 10, 15, 20, 30, 40, 60, 120, 180, 240, 300].first { Double($0 * 3) >= most } ?? Int((most / 180).rounded(.up)) * 60
        HStack(alignment: .top, spacing: 0) {
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(Array(bars.enumerated()), id: \.element.id) { k, b in
                    Button { selected = selected == b.index ? nil : b.index } label: {
                        VStack(spacing: 8) {
                            Spacer(minLength: 0)
                            UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                                .fill(selected == nil || selected == b.index ? Palette.mint : Palette.mark)
                                .frame(height: height * CGFloat(Double(b.seconds) / 60 / Double(step * 3)))
                                .frame(maxWidth: 24)
                                .padding(.horizontal, bars.count > 7 ? 5 : 8)
                            Text(bars.count < 8 || k % 3 == 0 ? label(b.index) : " ").font(.footnote).fixedSize()
                                .foregroundStyle(selected == b.index ? Palette.fg : Palette.fg2)
                                .frame(width: 10, height: 20)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(name(b.index)): \(Fmt.dur(b.seconds))")
                }
            }
            .background(alignment: .top) {
                VStack(spacing: 0) { ForEach(0..<4, id: \.self) { i in Rectangle().fill(Color.white.opacity(i == 3 ? 0.25 : 0.09)).frame(height: 1).frame(height: height / 3, alignment: .top) } }
            }
            // The numbers stand on their lines.
            VStack(spacing: 0) {
                ForEach([3, 2, 1, 0], id: \.self) { i in Text(axis(i * step, last: i == 3, hours: step >= 60)).frame(height: height / 3, alignment: .top).offset(y: -8) }
            }
            .font(.footnote).monospacedDigit().foregroundStyle(Palette.fg2)
            .frame(width: 50, alignment: .trailing)
            .accessibilityHidden(true)
        }
        .frame(height: height + 28, alignment: .top)
    }

    private func axis(_ m: Int, last: Bool, hours: Bool) -> String { hours ? "\(m / 60)" + (last ? " Std" : "") : "\(m)" + (last ? " Min" : "") }
}

/// The last 10 times, without numbers: faster or slower?
private struct Sparkline: View {
    var values: [Int]

    var body: some View {
        Canvas { ctx, size in
            guard let lo = values.min(), let hi = values.max() else { return }
            let pts = values.enumerated().map { i, v in
                CGPoint(x: values.count < 2 ? size.width - 6 : 2 + CGFloat(i) * (size.width - 8) / CGFloat(values.count - 1),
                        y: hi == lo ? 14 : 24 - 20 * CGFloat(v - lo) / CGFloat(hi - lo))
            }
            ctx.stroke(Path { $0.addLines(pts) }, with: .color(Color(hex: 0x8C8C8C)), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            if let p = pts.last {
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 6, y: p.y - 6, width: 12, height: 12)), with: .color(Palette.card))
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)), with: .color(Palette.mint))
            }
        }
    }
}
