import SwiftUI

enum Route: Hashable {
    case run
    case active
    case summary(UUID)
}

@main
struct ChorionApp: App {
    @State private var store = Store.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Palette.t1)
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(path: $path)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .run: RunListView(path: $path)
                    case .active: ActiveTaskView(path: $path)
                    case .summary(let id): SummaryView(path: $path, recordID: id)
                    }
                }
        }
        .background(Palette.screen)
        .onAppear(perform: applyLaunchArguments)
    }

    /// Screenshot helpers: `-demoRun` seeds the mockup's mid-run state, `-route run|active|summary` opens a screen.
    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-demoRun") { store.seedDemoRun() }
        if let i = args.firstIndex(of: "-route"), i + 1 < args.count {
            switch args[i + 1] {
            case "run": path = [.run]
            case "active": path = [.run, .active]
            case "summary": if let id = store.lastRecord?.id { path = [.summary(id)] }
            default: break
            }
        }
    }
}
