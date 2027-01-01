import SwiftUI

/// One chore: the usual time, the last 12 times and a few facts.
struct ChoreSheet: View {
    var id: UUID
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var selected: UUID?
    @State private var deleting = false

    var body: some View {
        if let c = store.chore(id) { content(c).fittedSheet() }
    }

    private func content(_ c: Chore) -> some View {
        let times = store.times(id), usual = store.usual(id)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(c.name).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                    Text(store.list(c.listID)?.name ?? "").font(.subheadline).foregroundStyle(Palette.fg2)
                }
                .padding(.top, 8)
                Spacer(minLength: 4)
                Menu {
                    Button("Bearbeiten", systemImage: "pencil") { router.sheet = .editChore(id) }
                    Button("Aufgabe löschen", systemImage: "trash", role: .destructive) { deleting = true }
                } label: { CircleIcon(icon: "ellipsis") }
                    .accessibilityLabel("Mehr")
                CircleButton("Schließen", "xmark") { dismiss() }
            }
            if let usual, let last = times.first {
                history(times, usual)
                facts(times, last)
            } else {
                Text("Noch nie gemessen. Beim ersten Mal läuft eine Stoppuhr.").font(.subheadline).foregroundStyle(Palette.fg2).padding(.vertical, 20)
            }
            Button { router.start(.chore(id), in: store) } label: { Label(store.isRunning(id) ? "Zum Timer" : "Starten", systemImage: "play.fill") }
                .buttonStyle(.wide)
        }
        .confirmationDialog("Aufgabe löschen?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Aufgabe löschen", role: .destructive) { dismiss(); withAnimation { store.delete(chore: id) } }
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Deine Zeiten bleiben in der Statistik.") }
    }

    private func history(_ times: [Entry], _ usual: Int) -> some View {
        let last = Array(times.prefix(12).reversed()), pick = last.first { $0.id == selected }
        let top = Double(max(last.map(\.seconds).max() ?? 1, usual)) * 1.08, height: CGFloat = 120
        let line = height * (1 - CGFloat(Double(usual) / top))
        return VStack(alignment: .leading, spacing: 0) {
            Text(Fmt.ms(pick?.seconds ?? usual)).font(.largeTitle.weight(.semibold)).monospacedDigit().padding(.top, 12)
            Text(pick.map { Calendar.current.isDateInToday($0.date) ? "Heute" : Fmt.day($0.date) }
                ?? (times.count < 2 ? "bisher einmal gemessen" : "üblich, aus den letzten \(min(5, times.count)) Malen"))
                .font(.subheadline).foregroundStyle(Palette.fg2)
            HStack(alignment: .top, spacing: 8) {
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(0..<12, id: \.self) { i in
                        if i < last.count {
                            let e = last[i]
                            Button { selected = selected == e.id ? nil : e.id } label: {
                                VStack(spacing: 0) {
                                    Spacer(minLength: 0)
                                    UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                                        .fill((selected ?? last.last?.id) == e.id ? Palette.mint : Palette.mark)
                                        .frame(width: 16, height: max(2, height * CGFloat(Double(e.seconds) / top)))
                                }
                                .frame(maxWidth: .infinity)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(Fmt.day(e.date)): \(Fmt.ms(e.seconds))")
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(height: height)
                .overlay(alignment: .top) {
                    Line().stroke(Palette.fg2, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])).frame(height: 1.5).offset(y: line).allowsHitTesting(false)
                }
                Text("üblich").font(.footnote).foregroundStyle(Palette.fg2).fixedSize().alignmentGuide(.top) { $0.height / 2 - line }
            }
            .padding(.top, 20)
        }
    }

    private func facts(_ times: [Entry], _ last: Entry) -> some View {
        let s = times.map(\.seconds)
        let rows = [("Schnellstes Mal", Fmt.ms(s.min()!)), ("Langsamstes Mal", Fmt.ms(s.max()!)), ("Zuletzt", Fmt.ago(last.date)),
                    ("Insgesamt", "\(Fmt.dur(s.reduce(0, +))) in \(Fmt.count(s.count, "Mal", "Malen"))")]
        return VStack(spacing: 0) {
            ForEach(rows, id: \.0) { r in
                if r.0 != rows[0].0 { Hairline() }
                HStack { Text(r.0).foregroundStyle(Palette.fg2); Spacer(); Text(r.1).monospacedDigit() }
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, 20)
    }
}

struct Line: Shape {
    func path(in r: CGRect) -> Path { Path { $0.move(to: CGPoint(x: 0, y: r.midY)); $0.addLine(to: CGPoint(x: r.maxX, y: r.midY)) } }
}
