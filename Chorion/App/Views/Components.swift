import SwiftUI

/// The large button. There is one white button per screen, and it is always the lowest one.
struct WideButton: ButtonStyle {
    var primary = true
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(TightLabel())
            .font(.body.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .frame(maxWidth: .infinity, minHeight: Layout.button)
            .foregroundStyle(!enabled ? Palette.fg2 : primary ? .black : Palette.fg)
            .background(enabled && primary ? Palette.fg : Palette.raise, in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension ButtonStyle where Self == WideButton {
    static var wide: WideButton { .init() }
    static var wideSecond: WideButton { .init(primary: false) }
}

struct TightLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) { configuration.icon.font(.subheadline.weight(.semibold)); configuration.title }
    }
}

/// A round icon button.
struct CircleButton: View {
    var title: String
    var icon: String
    var size = Layout.circle
    var fill = Palette.raise
    var ink = Palette.fg
    var action: () -> Void

    init(_ title: String, _ icon: String, size: CGFloat = Layout.circle, fill: Color = Palette.raise, ink: Color = Palette.fg, action: @escaping () -> Void) {
        self.title = title; self.icon = icon; self.size = size; self.fill = fill; self.ink = ink; self.action = action
    }

    var body: some View {
        Button(action: action) { CircleIcon(icon: icon, size: size, fill: fill, ink: ink) }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
    }
}

struct CircleIcon: View {
    var icon: String
    var size = Layout.circle
    var fill = Palette.raise
    var ink = Palette.fg
    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.39, weight: .semibold))
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(fill, in: Circle())
            .contentShape(Circle().inset(by: min(0, (size - Layout.circle) / 2)))
    }
}

/// One line under another, with a thin line between them.
struct Hairline: View {
    var body: some View { Rectangle().fill(Palette.hair).frame(height: 1) }
}

struct CardStack<Data: RandomAccessCollection, Row: View>: View where Data.Element: Identifiable {
    var data: Data
    var inset = Layout.pad
    @ViewBuilder var row: (Data.Element) -> Row

    var body: some View {
        VStack(spacing: 0) {
            ForEach(data) { x in
                row(x).overlay(alignment: .top) { if x.id != data.first?.id { Hairline().padding(.leading, inset) } }
            }
        }
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: Layout.radius, style: .continuous))
    }
}

/// Name, usual time and play. Finished: today's time and a check mark that takes it back.
struct ChoreRow: View {
    var chore: Chore
    var showsList = false
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        let running = store.isRunning(chore.id), done = store.isDone(chore) && !running
        HStack(spacing: 10) {
            if showsList {
                Image(systemName: store.list(chore.listID)?.icon ?? "checklist").font(.subheadline).foregroundStyle(Palette.fg2).frame(width: 24)
                    .accessibilityHidden(true)
            }
            Button { router.sheet = .chore(chore.id) } label: {
                Text(chore.name)
                    .foregroundStyle(done ? Palette.fg2 : Palette.fg)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: Layout.row, alignment: .leading)
                    .contentShape(Rectangle())
            }
            Group {
                if running, let s = store.session {
                    Ticking(session: s) { Text($0.text) }
                } else if done, let last = store.times(chore.id).first {
                    Text(Fmt.ms(last.seconds))
                } else {
                    Text(Fmt.min(store.usual(chore.id))).foregroundStyle(store.usual(chore.id) == nil ? Palette.fg2 : Palette.fg)
                }
            }
            .monospacedDigit()
            if done {
                CircleButton("Doch nicht erledigt", "checkmark", size: Layout.play, fill: .clear, ink: Palette.mint) { withAnimation { store.reopen(chore.id) } }
            } else {
                CircleButton(running ? "Timer öffnen" : "\(chore.name) starten", running ? "timer" : "play.fill", size: Layout.play,
                             fill: running ? Palette.mint : Palette.raise, ink: running ? .black : Palette.fg) { router.start(.chore(chore.id), in: store) }
            }
        }
        .buttonStyle(.plain)
        .padding(.leading, Layout.pad).padding(.trailing, 12)
        .frame(minHeight: Layout.row)
    }
}

/// Reads the timer once per second, on the second.
struct Ticking<Content: View>: View {
    var session: Session
    @ViewBuilder var content: (Readout) -> Content

    var body: some View {
        if let since = session.runningSince {
            TimelineView(.periodic(from: since.addingTimeInterval(-session.collected), by: 1)) { ctx in
                content(Readout(goal: session.goal, elapsed: session.elapsed(at: max(ctx.date.addingTimeInterval(0.05), .now))))
            }
        } else {
            content(Readout(goal: session.goal, elapsed: session.elapsed()))
        }
    }
}

/// The running timer above the tab bar.
struct MiniTimer: View {
    @Environment(Store.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        if let s = store.session, s.phase == .running, !router.timerOpen {
            HStack(spacing: 8) {
                Button { router.openTimer() } label: {
                    HStack(spacing: 12) {
                        Text(store.chore(s.choreID)?.name ?? "").lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        Ticking(session: s) { Text($0.text).monospacedDigit().foregroundStyle($0.mode == .over ? Palette.hot : Palette.mint) }
                    }
                    .font(.body.weight(.semibold))
                    .frame(height: Layout.row)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                CircleButton(s.isPaused ? "Weiter" : "Pause", s.isPaused ? "play.fill" : "pause.fill", fill: Palette.press) { store.toggle() }
                CircleButton("Fertig", "checkmark", fill: Palette.press) {
                    store.finish()
                    if store.session?.phase != .running { router.openTimer() }
                }
            }
            .padding(.leading, 20).padding(.trailing, 8)
            .background(Palette.raise, in: Capsule())
            .padding(.horizontal, Layout.gutter).padding(.bottom, 8)
        }
    }
}

struct SectionTitle: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.title2.weight(.semibold)).foregroundStyle(Palette.fg)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A sheet that is as high as its content.
struct FittedSheet: ViewModifier {
    @State private var height: CGFloat = 300
    func body(content: Content) -> some View {
        ScrollView {
            content
                .padding(.horizontal, Layout.gutter).padding(.top, 24).padding(.bottom, 12)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.card)
    }
}

extension View {
    func fittedSheet() -> some View { modifier(FittedSheet()) }
}
