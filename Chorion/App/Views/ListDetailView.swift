import SwiftUI

/// One list in your own order. Hold a chore to move it.
struct ListDetailView: View {
    var id: UUID
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @State private var deleting = false

    var body: some View {
        let open = store.open(in: id), done = store.finished(in: id), list = store.list(id)
        List {
            Section {
                ForEach(open) { ChoreRow(chore: $0).rowStyle() }
                    .onMove { store.move(in: id, from: $0, to: $1) }
                Button { router.sheet = .newChore(id) } label: {
                    Label("Aufgabe hinzufügen", systemImage: "plus")
                        .labelStyle(TightLabel())
                        .foregroundStyle(Palette.fg2)
                        .frame(maxWidth: .infinity, minHeight: Layout.button, alignment: .leading)
                        .padding(.leading, Layout.pad)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .rowStyle()
            } header: {
                if let list, list.temporary {
                    Text(store.temporaryText(list)).font(.subheadline).foregroundStyle(Palette.fg2).textCase(nil)
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
                }
            }
            if !done.isEmpty {
                Section {
                    ForEach(done) { ChoreRow(chore: $0).rowStyle() }
                } header: {
                    SectionTitle(list?.temporary == true ? "Erledigt" : "Heute erledigt").textCase(nil)
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 4, trailing: 0))
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(20)
        .contentMargins(.horizontal, Layout.gutter, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Palette.screen)
        .safeAreaInset(edge: .bottom) {
            if store.isRunning {
                MiniTimer()
            } else if !open.isEmpty {
                let s = store.seconds(open)
                Button { router.start(.list(id), in: store) } label: { Label("Alle starten" + (s > 0 ? ", " + Fmt.dur(s) : ""), systemImage: "play.fill") }
                    .buttonStyle(.wide)
                    .padding(.horizontal, Layout.gutter).padding(.bottom, 8)
            }
        }
        .navigationTitle(list?.name ?? "")
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Menu("Mehr", systemImage: "ellipsis") {
                    Button("Liste bearbeiten", systemImage: "pencil") { router.sheet = .editList(id) }
                    Button("Liste löschen", systemImage: "trash", role: .destructive) { deleting = true }
                }
                Button("Neue Aufgabe", systemImage: "plus") { router.sheet = .newChore(id) }
            }
        }
        .confirmationDialog("Liste mit allen Aufgaben löschen?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Liste löschen", role: .destructive) { router.path = []; store.delete(list: id) }
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Deine Zeiten bleiben in der Statistik.") }
        .onChange(of: list == nil) { if store.list(id) == nil { router.path = [] } }
    }
}

private extension View {
    func rowStyle() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Palette.card)
            .listRowSeparatorTint(Palette.hair)
            .alignmentGuide(.listRowSeparatorLeading) { _ in Layout.pad }
            .alignmentGuide(.listRowSeparatorTrailing) { $0.width }
    }
}
