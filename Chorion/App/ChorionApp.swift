import SwiftUI

@main
struct ChorionApp: App {
    @State private var store = Store.shared
    @State private var router = Router()

    /// Here and not in a view: a button on the lock screen can start the app without any screen.
    init() { Store.shared.connect() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(router)
                .preferredColorScheme(.dark)
                .tint(Palette.fg)
        }
    }
}

/// Which screen is open.
@MainActor
@Observable
final class Router {
    enum Tab: Hashable { case lists, stats }
    enum Sheet: Identifiable, Hashable {
        case chore(UUID), newList, newChore(UUID), editList(UUID), editChore(UUID)
        var id: Self { self }
    }

    var tab: Tab = .lists
    var path: [UUID] = []
    var sheet: Sheet?
    var timerOpen = false
    /// A chore or list that waits for an answer, because another timer runs.
    var waiting: Waiting?

    enum Waiting: Hashable {
        case chore(UUID), list(UUID)
        var chore: UUID? { if case .chore(let id) = self { id } else { nil } }
    }

    func start(_ w: Waiting, in store: Store) {
        if case .chore(let id) = w, store.isRunning(id) { return openTimer() }
        if store.isRunning { sheet = nil; waiting = w; return }
        begin(w, in: store)
    }

    func begin(_ w: Waiting, in store: Store) {
        waiting = nil
        switch w {
        case .chore(let id): store.start(id)
        case .list(let id): store.startList(id)
        }
        if store.session != nil { openTimer() }
    }

    func openTimer() {
        sheet = nil
        withAnimation(.smooth(duration: 0.4)) { timerOpen = true }
    }

    func closeTimer() { withAnimation(.smooth(duration: 0.4)) { timerOpen = false } }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var phase

    var body: some View {
        @Bindable var router = router
        ZStack {
            TabView(selection: $router.tab) {
                ListsView()
                    .tabItem { Label("Listen", systemImage: "checklist") }
                    .tag(Router.Tab.lists)
                StatsView()
                    .tabItem { Label("Statistik", systemImage: "chart.bar.fill") }
                    .tag(Router.Tab.stats)
            }
            .accessibilityHidden(router.timerOpen)

            if router.timerOpen, store.session != nil {
                TimerView()
                    .transition(.move(edge: .bottom))
                    .zIndex(1)
            }
        }
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .chore(let id): ChoreSheet(id: id)
            case .newList: ListForm(list: nil)
            case .editList(let id): ListForm(list: store.list(id))
            case .newChore(let list): ChoreForm(chore: nil, listID: list)
            case .editChore(let id): ChoreForm(chore: store.chore(id), listID: store.chore(id)?.listID)
            }
        }
        .confirmationDialog("„\(store.chore(store.session?.choreID)?.name ?? "")“ läuft noch.", isPresented: Binding { router.waiting != nil } set: { if !$0 { router.waiting = nil } },
                            titleVisibility: .visible, presenting: router.waiting) { w in
            Button("Als fertig speichern und wechseln") { store.finish(); store.leave(for: w.chore); router.begin(w, in: store) }
            Button("Ohne Zeit wechseln", role: .destructive) { router.begin(w, in: store) }
            Button("Abbrechen", role: .cancel) {}
        }
        .onOpenURL { _ in if store.session != nil { router.openTimer() } }
        .onChange(of: phase) {
            guard phase == .active else { return }
            store.refreshDay()
            // The last chore can end on the lock screen. Its result is still to be seen.
            if let s = store.session, s.phase != .running, !router.timerOpen { router.openTimer() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in store.refreshDay() }
        .onAppear {
            #if DEBUG
            if Demo.isOn { return Demo.open(store, router) }
            #endif
            if let s = store.session, s.phase != .running { router.timerOpen = true }
        }
    }
}
