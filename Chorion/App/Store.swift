import Foundation
import Observation

@MainActor
@Observable
final class Store {
    static let shared = Store()

    private(set) var lists: [ChoreList] = []
    private(set) var chores: [Chore] = []
    private(set) var entries: [Entry] = [] { didSet { index() } }
    private(set) var session: Session?
    /// The short note about the last chore, while the next one already runs.
    private(set) var note: Note?
    /// Start of the current day. Changes at midnight, so finished chores are open again.
    private(set) var today = Calendar.current.startOfDay(for: .now)

    struct Note: Equatable {
        var result: Session.Result
        var until: Date
        fileprivate var back: Session
        static func == (a: Note, b: Note) -> Bool { a.result == b.result && a.until == b.until }
    }

    /// The countdown starts after this many times. Before that it is a stopwatch.
    static let timesForCountdown = 3

    /// Newest first, per chore.
    private var history: [UUID: [Entry]] = [:]
    @ObservationIgnored private let live = LiveActivityController()
    /// Nil keeps everything in memory (tests and the demo data).
    @ObservationIgnored private var url: URL?

    private convenience init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        #if DEBUG
        if Demo.isOn {
            self.init(folder: nil, snapshot: Demo.snapshot())
            return
        }
        #endif
        self.init(folder: dir, snapshot: nil)
    }

    init(folder: URL?, snapshot: Snapshot?) {
        url = folder?.appendingPathComponent("chorion-2.json")
        var s = snapshot ?? Snapshot()
        if let folder, let url {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: url.path) {
                if let data = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode(Snapshot.self, from: data) {
                    s = saved
                } else {
                    // Never write over a file that could not be read. If it cannot be moved, this start of the app saves nothing.
                    do { try FileManager.default.moveItem(at: url, to: folder.appendingPathComponent("chorion-2-unreadable-\(UUID()).json")) } catch { self.url = nil }
                }
            } else if let data = try? Data(contentsOf: folder.appendingPathComponent("chorion.json")),
                      let old = try? JSONDecoder().decode(LegacySnapshot.self, from: data) {
                s = old.migrated()
            }
        }
        lists = s.lists; chores = s.chores; entries = s.entries; session = s.session
        index()
        save()
    }

    /// Connects the Live Activity. Only the store of the app does this.
    func connect() {
        IntentBridge.handler = { [weak self] in
            switch $0 {
            case .toggle: self?.toggle()
            case .finish: self?.finish()
            }
        }
        live.resync = { [weak self] in self?.syncLive() }
        syncLive()
    }

    func refreshDay() {
        let d = Calendar.current.startOfDay(for: .now)
        if d != today { today = d }
    }

    // MARK: Values

    func chore(_ id: UUID?) -> Chore? { chores.first { $0.id == id } }
    func list(_ id: UUID?) -> ChoreList? { lists.first { $0.id == id } }
    func times(_ id: UUID) -> [Entry] { history[id] ?? [] }
    /// The middle of the last 5 times.
    func usual(_ id: UUID) -> Int? { times(id).prefix(5).map(\.seconds).median }
    func goal(_ id: UUID) -> Int? { timesUntilCountdown(id) > 0 ? nil : usual(id) }
    func timesUntilCountdown(_ id: UUID) -> Int { Self.timesForCountdown - times(id).count }
    func isTemporary(_ c: Chore) -> Bool { list(c.listID)?.temporary ?? false }
    func isDoneToday(_ id: UUID) -> Bool { times(id).first.map { $0.date >= today } ?? false }
    func isDone(_ c: Chore) -> Bool { isTemporary(c) ? c.done : isDoneToday(c.id) }
    func chores(in list: UUID) -> [Chore] { chores.filter { $0.listID == list } }
    func open(in list: UUID) -> [Chore] { chores(in: list).filter { !isDone($0) } }
    func finished(in list: UUID) -> [Chore] { chores(in: list).filter(isDone) }
    var finishedToday: [Chore] { chores.filter { isDone($0) && isDoneToday($0.id) } }
    func seconds(_ cs: [Chore]) -> Int { cs.compactMap { usual($0.id) }.reduce(0, +) }
    func isRunning(_ id: UUID) -> Bool { session?.phase == .running && session?.choreID == id }
    var isRunning: Bool { session?.phase == .running }

    /// The temporary list that is finished now, if there is one.
    var endedList: ChoreList? {
        guard let s = session, let l = list(s.listID ?? chore(s.choreID)?.listID), l.temporary, open(in: l.id).isEmpty else { return nil }
        return l
    }

    /// What comes after the current chore: the rest of the list that runs, or the first open chore of the same list.
    var next: Chore? {
        guard let s = session else { return nil }
        if s.isRound {
            guard let i = s.queue.firstIndex(of: s.choreID) else { return nil }
            return s.queue[(i + 1)...].lazy.compactMap { self.chore($0) }.first { !self.isDone($0) }
        }
        return chore(s.choreID).flatMap { c in open(in: c.listID).first { $0.id != c.id } }
    }

    // MARK: Timer

    func start(_ id: UUID) { begin(id, queue: [id], list: nil) }

    func startList(_ id: UUID) {
        let q = open(in: id).map(\.id)
        if let first = q.first { begin(first, queue: q, list: id) }
    }

    private func begin(_ id: UUID, queue: [UUID], list: UUID?) {
        guard chore(id) != nil else { return }
        note = nil
        session = Session(choreID: id, queue: queue, listID: list, goal: goal(id), runningSince: .now)
        commit()
    }

    func startNext() {
        guard let s = session, let n = next else { return }
        advance(s, to: n.id)
        commit()
    }

    private func advance(_ s: Session, to id: UUID) {
        var x = s
        x.choreID = id
        if !s.isRound { x.id = UUID(); x.queue = [id]; x.results = [] }
        x.goal = goal(id); x.collected = 0; x.runningSince = .now; x.phase = .running
        session = x
    }

    func toggle() {
        guard var s = session, s.phase == .running else { return }
        if let since = s.runningSince { s.collected += Date.now.timeIntervalSince(since); s.runningSince = nil } else { s.runningSince = .now }
        session = s
        commit()
    }

    func finish() {
        guard var s = session, s.phase == .running, let c = chore(s.choreID) else { return }
        s.collected = TimeInterval(max(1, s.elapsed())); s.runningSince = nil
        let back = s
        let entry = Entry(choreID: c.id, date: .now, seconds: Int(s.collected))
        let result = Session.Result(entryID: entry.id, choreID: c.id, name: c.name, seconds: entry.seconds, goal: s.goal)
        entries.append(entry)
        if isTemporary(c) { setDone(c.id, true) }
        s.results.append(result)
        session = s
        note = nil
        if s.isRound, let n = next {
            advance(s, to: n.id)
            note = Note(result: result, until: .now.addingTimeInterval(6), back: back)
        } else {
            // Read first: `endedList` reads the session that changes here.
            s.phase = s.isRound || endedList != nil ? .summary : .result
            session = s
        }
        commit()
    }

    /// "Zurück" in the note: the last chore runs again from the same second.
    func undoFinish() {
        guard let n = note else { return }
        entries.removeAll { $0.id == n.result.entryID }
        setDone(n.result.choreID, false)
        session = n.back
        session?.runningSince = .now
        note = nil
        commit()
    }

    func dropNote() { note = nil }

    /// In a list: go to the next chore without a time. One chore alone: stop.
    func skip() {
        guard let s = session, s.phase == .running else { return }
        note = nil
        if s.isRound, let n = next {
            advance(s, to: n.id)
        } else if s.isRound, !s.results.isEmpty {
            session?.phase = .summary
            session?.runningSince = nil
        } else {
            session = nil
        }
        commit()
    }

    /// Closes the result or the summary. A finished temporary list goes away, or is open again for next time.
    /// It stays as it is when `next`, the chore that starts now, is in it.
    func leave(keepList: Bool = false, for next: UUID? = nil) {
        guard let s = session, s.phase != .running else { return }
        if s.phase == .summary, let l = endedList, l.id != chore(next)?.listID {
            if keepList { for c in chores(in: l.id) { setDone(c.id, false) } } else { remove(list: l.id) }
        }
        session = nil
        commit()
    }

    // MARK: Lists and chores

    /// The check mark in "Heute erledigt": the chore is open again, and the times from today go.
    func reopen(_ id: UUID) {
        setDone(id, false)
        entries.removeAll { $0.choreID == id && $0.date >= today }
        commit()
    }

    @discardableResult
    func save(list: ChoreList) -> UUID {
        if let i = lists.firstIndex(where: { $0.id == list.id }) { lists[i] = list } else { lists.append(list) }
        commit()
        return list.id
    }

    func save(chore: Chore) {
        if let i = chores.firstIndex(where: { $0.id == chore.id }) { chores[i] = chore } else { chores.append(chore) }
        commit()
    }

    /// Times stay in the statistics.
    func delete(chore id: UUID) {
        if session?.choreID == id { session = nil; note = nil }
        chores.removeAll { $0.id == id }
        commit()
    }

    func delete(list id: UUID) {
        if let s = session, chore(s.choreID)?.listID == id { session = nil; note = nil }
        remove(list: id)
        commit()
    }

    func move(in list: UUID, from: IndexSet, to: Int) {
        var open = open(in: list)
        open.move(fromOffsets: from, toOffset: to)
        let ids = Set(open.map(\.id))
        let slots = chores.indices.filter { ids.contains(chores[$0].id) }
        for (slot, c) in zip(slots, open) { chores[slot] = c }
        commit()
    }

    private func remove(list id: UUID) {
        lists.removeAll { $0.id == id }
        chores.removeAll { $0.listID == id }
    }

    private func setDone(_ id: UUID, _ done: Bool) {
        if let i = chores.firstIndex(where: { $0.id == id }) { chores[i].done = done }
    }

    // MARK: Plumbing

    private func index() { history = Dictionary(grouping: entries, by: \.choreID).mapValues { $0.sorted { $0.date > $1.date } } }

    private func commit() {
        // Without its chore, "Zurück" has nothing to go back to.
        if let n = note, chore(n.result.choreID) == nil { note = nil }
        refreshDay()
        save()
        syncLive()
    }

    private func syncLive() { live.sync(session: session, name: chore(session?.choreID)?.name, list: list(chore(session?.choreID)?.listID)?.name) }

    private func save() {
        guard let url, let data = try? JSONEncoder().encode(Snapshot(lists: lists, chores: chores, entries: entries, session: session)) else { return }
        try? data.write(to: url, options: .atomic)
    }

    #if DEBUG
    /// The demo opens a screen in a given state.
    func demo(_ change: (inout Snapshot) -> Void) {
        var s = Snapshot(lists: lists, chores: chores, entries: entries, session: session)
        change(&s)
        lists = s.lists; chores = s.chores; entries = s.entries; session = s.session
        commit()
    }
    #endif
}
