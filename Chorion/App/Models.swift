import Foundation

struct ChoreList: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    /// SF Symbol name.
    var icon: String
    /// Goes away when all its chores are done.
    var temporary = false

    static let icons = ["refrigerator.fill", "shower.fill", "washer.fill", "sofa.fill", "bed.double.fill", "leaf.fill", "person.2.fill"]
}

struct Chore: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var listID: UUID
    /// Only used in a temporary list. In a normal list a chore is done when it has a time from today.
    var done = false
}

/// One measured time.
struct Entry: Codable, Identifiable, Hashable {
    var id = UUID()
    var choreID: UUID
    var date: Date
    var seconds: Int
}

/// The running timer, for one chore or for a whole list.
struct Session: Codable {
    enum Phase: String, Codable { case running, result, summary }
    struct Result: Codable, Hashable, Identifiable {
        var id: UUID { entryID }
        var entryID: UUID
        var choreID: UUID
        var name: String
        var seconds: Int
        var goal: Int?
    }

    var id = UUID()
    var choreID: UUID
    var queue: [UUID]
    /// Set when a whole list runs.
    var listID: UUID?
    /// The usual time, fixed at the start. Nil: stopwatch.
    var goal: Int?
    /// Seconds from before the last pause.
    var collected: TimeInterval = 0
    var runningSince: Date?
    var results: [Result] = []
    var phase: Phase = .running

    var isRound: Bool { queue.count > 1 }
    var isPaused: Bool { phase == .running && runningSince == nil }
    var position: String? { queue.firstIndex(of: choreID).flatMap { isRound ? "\($0 + 1) von \(queue.count)" : nil } }

    func elapsed(at now: Date = .now) -> Int {
        max(0, Int(collected + (runningSince.map { now.timeIntervalSince($0) } ?? 0)))
    }
}

/// What the timer shows at one moment.
struct Readout: Equatable {
    enum Mode { case down, over, stopwatch }
    var mode: Mode
    var text: String
    /// How full the screen is, 0...1.
    var level: Double

    init(goal: Int?, elapsed e: Int) {
        guard let goal, goal > 0 else { mode = .stopwatch; text = Fmt.ms(e); level = 0; return }
        if e <= goal {
            mode = .down; text = Fmt.ms(goal - e); level = Double(goal - e) / Double(goal)
        } else {
            mode = .over; text = "+" + Fmt.ms(e - goal); level = 1
        }
    }
}

/// Everything the app saves.
struct Snapshot: Codable {
    var lists: [ChoreList] = []
    var chores: [Chore] = []
    var entries: [Entry] = []
    var session: Session?
}

extension Array where Element == Int {
    var median: Int? {
        guard !isEmpty else { return nil }
        let s = sorted(), m = count / 2
        return count % 2 == 1 ? s[m] : Int((Double(s[m - 1] + s[m]) / 2).rounded())
    }
}

/// The first version of the app: fixed categories, and one "Run" with all tasks. Its file stays on the phone unchanged.
struct LegacySnapshot: Decodable {
    struct Task: Decodable { var id: UUID; var name: String; var kategorie: String }
    struct RunItem: Decodable { var handgriffID: UUID; var status: String; var angesammelt: TimeInterval }
    struct Run: Decodable { var gestartet: Date; var items: [RunItem] }
    struct Record: Decodable {
        struct Item: Decodable { var name: String; var ist: Int }
        var datum: Date; var gesamt: Int; var delta: Int; var items: [Item]
    }

    var handgriffe: [Task]
    var run: Run?
    var records: [Record]

    /// Categories become lists, and measured times keep their date.
    func migrated() -> Snapshot {
        var s = Snapshot()
        let icons = ["Aufräumen": "sofa.fill", "Putzen": "shower.fill", "Kürzen": "leaf.fill"]
        for name in ["Aufräumen", "Putzen", "Kürzen"] {
            let tasks = handgriffe.filter { $0.kategorie == name }
            guard !tasks.isEmpty else { continue }
            let list = ChoreList(name: name, icon: icons[name] ?? "leaf.fill")
            s.lists.append(list)
            s.chores += tasks.map { Chore(id: $0.id, name: $0.name, listID: list.id) }
        }
        // The first version came with one invented run. It is not a real time.
        for r in records where !(r.gesamt == 2472 && r.delta == -134 && r.items.count == 8) {
            for item in r.items {
                // Records had only the name. A deleted task keeps its time, but under an ID that no chore has.
                s.entries.append(Entry(choreID: handgriffe.first { $0.name == item.name }?.id ?? UUID(), date: r.datum, seconds: item.ist))
            }
        }
        for item in run?.items ?? [] where item.status == "erledigt" && item.angesammelt >= 1 {
            s.entries.append(Entry(choreID: item.handgriffID, date: run?.gestartet ?? .now, seconds: Int(item.angesammelt)))
        }
        return s
    }
}
