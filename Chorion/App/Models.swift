import Foundation

enum Kategorie: String, Codable, CaseIterable, Identifiable {
    case aufraeumen = "Aufräumen"
    case putzen = "Putzen"
    case kuerzen = "Kürzen"
    var id: String { rawValue }
}

struct Handgriff: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var kategorie: Kategorie
    /// Seconds of the last measured run. Nil until the first run.
    var letzteDauer: Int?
}

enum ItemStatus: String, Codable {
    case offen, laeuft, pausiert, erledigt, uebersprungen
}

struct RunItem: Codable, Identifiable, Hashable {
    var id: UUID { handgriffID }
    var handgriffID: UUID
    /// Target fixed at run start (the last duration).
    var ziel: Int?
    var status: ItemStatus = .offen
    /// Seconds collected before the current running stretch.
    var angesammelt: TimeInterval = 0
    var laeuftSeit: Date?

    func elapsed(at now: Date) -> Int {
        Int(angesammelt + (laeuftSeit.map { now.timeIntervalSince($0) } ?? 0))
    }

    var isClosed: Bool { status == .erledigt || status == .uebersprungen }
}

struct Run: Codable {
    var id = UUID()
    var gestartet: Date
    var items: [RunItem]
    var aktivID: UUID?
    var zuletztErledigt: UUID?

    func total(at now: Date) -> Int { Int(now.timeIntervalSince(gestartet)) }
    var doneCount: Int { items.filter { $0.status == .erledigt }.count }
}

struct RunRecord: Codable, Identifiable, Hashable {
    struct Eintrag: Codable, Hashable, Identifiable {
        var id = UUID()
        var name: String
        var kategorie: Kategorie
        var ziel: Int?
        var ist: Int
        var delta: Int? { ziel.map { ist - $0 } }
    }

    var id = UUID()
    var datum: Date
    var gesamt: Int
    /// Sum of (actual − target) over the timed tasks. Negative is faster.
    var delta: Int
    var items: [Eintrag]
}

/// What the timer shows for one task at one moment.
struct TimerReadout {
    enum Mode { case down, over, watch }
    var mode: Mode
    var big: String
    var row: String
    /// 0...1 for the ring: remaining (down), overtime share (over), seconds in the minute (watch).
    var frac: Double
    var sub: String

    init(target: Int?, elapsed e: Int) {
        guard let t = target, t > 0 else {
            mode = .watch; big = Fmt.mmss(e); row = Fmt.ms(e)
            frac = Double(e % 60) / 60; sub = "Erster Lauf, Stoppuhr"
            return
        }
        if e <= t {
            mode = .down; big = Fmt.mmss(t - e); row = Fmt.ms(t - e)
            frac = Double(t - e) / Double(t); sub = "noch bis zur Zielzeit"
        } else {
            mode = .over; big = Fmt.minus + Fmt.mmss(e - t); row = Fmt.minus + Fmt.ms(e - t)
            frac = min(1, Double(e - t) / Double(t)); sub = "\(Fmt.ms(e - t)) über dem letzten Run"
        }
    }
}
