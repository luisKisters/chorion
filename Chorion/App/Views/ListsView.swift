import SwiftUI

/// All lists as tiles, and what you finished today.
struct ListsView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            ScrollView {
                if store.lists.isEmpty { FirstStart() } else { tiles }
            }
            .scrollIndicators(.hidden)
            .background(Palette.screen)
            .safeAreaInset(edge: .bottom) { MiniTimer() }
            .navigationTitle("Listen")
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                if !store.lists.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) { Button("Neue Liste", systemImage: "plus") { router.sheet = .newList } }
                }
            }
            .navigationDestination(for: UUID.self) { ListDetailView(id: $0) }
        }
    }

    private var tiles: some View {
        let odd = store.lists.count % 2 == 1
        return VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: [GridItem(spacing: 12), GridItem(spacing: 12)], spacing: 12) {
                ForEach(odd ? store.lists.dropLast() : store.lists[...]) { ListTile(list: $0) }
            }
            if odd, let last = store.lists.last { ListTile(list: last) }
            if !store.finishedToday.isEmpty {
                VStack(spacing: 4) {
                    SectionTitle("Heute erledigt")
                    CardStack(data: store.finishedToday, inset: 50) { ChoreRow(chore: $0, showsList: true) }
                }
                .padding(.top, 20)
            }
        }
        .padding(.horizontal, Layout.gutter).padding(.vertical, 12)
    }
}

private struct ListTile: View {
    var list: ChoreList
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        let open = store.open(in: list.id), all = store.chores(in: list.id), seconds = store.seconds(open)
        Button { router.path = [list.id] } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    CircleIcon(icon: list.icon, size: 40)
                    Spacer()
                    if open.isEmpty && !all.isEmpty { Image(systemName: "checkmark") } else { Text("\(open.count)") }
                }
                .foregroundStyle(Palette.fg2)
                Spacer(minLength: 12)
                Text(list.name).fontWeight(.semibold).lineLimit(2).multilineTextAlignment(.leading)
                Text(list.temporary ? store.temporaryText(list) : all.isEmpty ? "Noch leer" : open.isEmpty ? "Heute erledigt" : seconds == 0 ? "Noch keine Zeiten" : Fmt.dur(seconds))
                    .font(.subheadline).foregroundStyle(Palette.fg2)
            }
            .monospacedDigit()
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: Layout.radius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Layout.radius, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

extension Store {
    /// "Temporär, 2 von 5 erledigt"
    func temporaryText(_ l: ChoreList) -> String {
        let all = chores(in: l.id)
        return "Temporär" + (all.isEmpty ? "" : ", \(all.filter(\.done).count) von \(all.count) erledigt")
    }
}

/// The first start: ready lists that you can add with one tap.
private struct FirstStart: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    private struct Template: Identifiable {
        var id: String { name }
        var name: String, icon: String, chores: [String]
    }

    private let templates = [
        Template(name: "Küche", icon: "refrigerator.fill", chores: ["Spülmaschine ausräumen", "Arbeitsfläche abwischen", "Herd putzen", "Spüle schrubben", "Kühlschrank aussortieren", "Müll rausbringen"]),
        Template(name: "Bad", icon: "shower.fill", chores: ["Dusche putzen", "Waschbecken und Spiegel", "WC putzen", "Handtücher wechseln"]),
        Template(name: "Wäsche", icon: "washer.fill", chores: ["Waschmaschine füllen", "Wäsche aufhängen", "Wäsche zusammenlegen"]),
        Template(name: "Wohnzimmer", icon: "sofa.fill", chores: ["Staubsaugen", "Staub wischen", "Pflanzen gießen", "Fenster putzen"]),
    ]

    var body: some View {
        VStack(spacing: 8) {
            SectionTitle("Womit willst du anfangen?")
            VStack(spacing: 0) {
                CardStack(data: templates, inset: 50) { t in
                    Button { add(t) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: t.icon).font(.subheadline).foregroundStyle(Palette.fg2).frame(width: 24)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(t.name)
                                Text(Fmt.count(t.chores.count, "Aufgabe", "Aufgaben")).font(.subheadline).foregroundStyle(Palette.fg2)
                            }
                            Spacer()
                            CircleIcon(icon: "plus", size: Layout.play)
                        }
                        .padding(.leading, Layout.pad).padding(.trailing, 12)
                        .frame(minHeight: Layout.row)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            Button("Eigene Liste") { router.sheet = .newList }
                .buttonStyle(.wideSecond)
                .padding(.top, 8)
        }
        .padding(.horizontal, Layout.gutter).padding(.vertical, 12)
    }

    private func add(_ t: Template) {
        withAnimation {
            let id = store.save(list: ChoreList(name: t.name, icon: t.icon))
            for n in t.chores { store.save(chore: Chore(name: n, listID: id)) }
        }
    }
}
