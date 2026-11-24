import Foundation
import Observation

@MainActor
@Observable
final class Store {
    static let shared = Store()

    var handgriffe: [Handgriff] = []
    var run: Run?
    var records: [RunRecord] = []

    @ObservationIgnored let live = LiveActivityController()
    @ObservationIgnored private let url: URL

    private struct Snapshot: Codable {
        var handgriffe: [Handgriff]
        var run: Run?
        var records: [RunRecord]
    }

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("chorion.json")
        if let data = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            handgriffe = s.handgriffe; run = s.run; records = s.records
        } else {
            seed()
        }
        IntentBridge.handler = { [weak self] cmd in
            switch cmd {
            case .toggle: self?.toggle()
            case .finish: self?.finish()
            }
        }
        live.resync = { [weak self] in self?.syncLive() }
        syncLive()
    }

    // MARK: Lookups

    var lastRecord: RunRecord? { records.last }

    func handgriff(_ id: UUID) -> Handgriff? { handgriffe.first { $0.id == id } }

    var aktivesItem: RunItem? {
        guard let run, let id = run.aktivID else { return nil }
        return run.items.first { $0.handgriffID == id }
    }

    var naechstesItem: RunItem? {
        run?.items.first { $0.status == .offen || $0.status == .pausiert }
    }

    func grouped<T>(_ list: [T], kategorie: (T) -> Kategorie?) -> [(Kategorie, [T])] {
        Kategorie.allCases.compactMap { k in
            let xs = list.filter { kategorie($0) == k }
            return xs.isEmpty ? nil : (k, xs)
        }
    }

    // MARK: Run

    func startRun() {
        let ordered = grouped(handgriffe) { $0.kategorie }.flatMap(\.1)
        run = Run(gestartet: .now, items: ordered.map { RunItem(handgriffID: $0.id, ziel: $0.letzteDauer) })
        commit()
    }

    func start(_ id: UUID) {
        guard var r = run, let idx = r.items.firstIndex(where: { $0.handgriffID == id }), !r.items[idx].isClosed else { return }
        let now = Date.now
        if let cur = r.aktivID, cur != id, let ci = r.items.firstIndex(where: { $0.handgriffID == cur }), r.items[ci].status == .laeuft {
            Self.freeze(&r.items[ci], now, to: .pausiert)
        }
        if r.items[idx].status != .laeuft {
            r.items[idx].status = .laeuft
            r.items[idx].laeuftSeit = now
        }
        r.aktivID = id
        run = r
        commit()
    }

    func toggle() {
        guard var r = run, let id = r.aktivID, let i = r.items.firstIndex(where: { $0.handgriffID == id }) else { return }
        if r.items[i].status == .laeuft {
            Self.freeze(&r.items[i], .now, to: .pausiert)
        } else {
            r.items[i].status = .laeuft
            r.items[i].laeuftSeit = .now
        }
        run = r
        commit()
    }

    func finish() { close(as: .erledigt) }
    func skip() { close(as: .uebersprungen) }

    private func close(as status: ItemStatus) {
        guard var r = run, let id = r.aktivID, let i = r.items.firstIndex(where: { $0.handgriffID == id }) else { return }
        Self.freeze(&r.items[i], .now, to: status)
        if status == .erledigt { r.zuletztErledigt = id }
        r.aktivID = nil
        run = r
        commit()
    }

    /// Tap on a done or skipped row: back to open.
    func reopen(_ id: UUID) {
        guard var r = run, let i = r.items.firstIndex(where: { $0.handgriffID == id }) else { return }
        r.items[i].status = .offen
        r.items[i].angesammelt = 0
        r.items[i].laeuftSeit = nil
        run = r
        commit()
    }

    @discardableResult
    func endRun() -> RunRecord? {
        guard let r = run else { return nil }
        let now = Date.now
        let done = r.items.filter { $0.status == .erledigt }
        let eintraege: [RunRecord.Eintrag] = done.compactMap { item in
            guard let h = handgriff(item.handgriffID) else { return nil }
            return .init(name: h.name, kategorie: h.kategorie, ziel: item.ziel, ist: item.elapsed(at: now))
        }
        let delta = eintraege.compactMap(\.delta).reduce(0, +)
        let record = RunRecord(datum: now, gesamt: r.total(at: now), delta: delta, items: eintraege)
        for item in done {
            if let i = handgriffe.firstIndex(where: { $0.id == item.handgriffID }) {
                handgriffe[i].letzteDauer = item.elapsed(at: now)
            }
        }
        records.append(record)
        run = nil
        commit()
        return record
    }

    // MARK: List

    func add(name: String, kategorie: Kategorie, toRun: Bool) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let h = Handgriff(name: trimmed, kategorie: kategorie)
        handgriffe.append(h)
        if toRun { run?.items.append(RunItem(handgriffID: h.id, ziel: nil)) }
        commit()
    }

    func delete(_ id: UUID) {
        handgriffe.removeAll { $0.id == id }
        run?.items.removeAll { $0.handgriffID == id && $0.status == .offen }
        commit()
    }

    // MARK: Plumbing

    private static func freeze(_ item: inout RunItem, _ now: Date, to status: ItemStatus) {
        if let since = item.laeuftSeit { item.angesammelt += now.timeIntervalSince(since) }
        item.laeuftSeit = nil
        item.status = status
    }

    private func commit() {
        save()
        syncLive()
    }

    private func syncLive() {
        live.sync(run: run) { [weak self] id in self?.handgriff(id) }
    }

    private func save() {
        let s = Snapshot(handgriffe: handgriffe, run: run, records: records)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: url, options: .atomic) }
    }

    /// The mockup's state: 3 done, "Herd" running 13 s before its target.
    func seedDemoRun() {
        handgriffe = []; records = []
        seed()
        let now = Date.now
        let done: [String: Int] = ["Spülmaschine ausräumen": 288, "Schränke": 478, "Tisch abwischen": 117]
        var items = grouped(handgriffe) { $0.kategorie }.flatMap(\.1).map { RunItem(handgriffID: $0.id, ziel: $0.letzteDauer) }
        for i in items.indices {
            let name = handgriff(items[i].handgriffID)?.name ?? ""
            if let d = done[name] { items[i].status = .erledigt; items[i].angesammelt = TimeInterval(d) }
            if name == "Herd" { items[i].status = .laeuft; items[i].laeuftSeit = now.addingTimeInterval(-568) }
        }
        let herd = handgriffe.first { $0.name == "Herd" }?.id
        run = Run(gestartet: now.addingTimeInterval(-1510), items: items, aktivID: herd,
                  zuletztErledigt: handgriffe.first { $0.name == "Tisch abwischen" }?.id)
        commit()
    }

    private func seed() {
        handgriffe = [
            .init(name: "Spülmaschine ausräumen", kategorie: .aufraeumen, letzteDauer: 320),
            .init(name: "Schränke", kategorie: .aufraeumen, letzteDauer: 408),
            .init(name: "Einkäufe verstauen", kategorie: .aufraeumen, letzteDauer: nil),
            .init(name: "Tisch abwischen", kategorie: .putzen, letzteDauer: 125),
            .init(name: "Herd", kategorie: .putzen, letzteDauer: 581),
            .init(name: "Spüle", kategorie: .putzen, letzteDauer: 270),
            .init(name: "Arbeitsfläche", kategorie: .putzen, letzteDauer: 192),
            .init(name: "Kräuter kürzen", kategorie: .kuerzen, letzteDauer: 180),
        ]
        let items: [(String, Kategorie, Int?, Int)] = [
            ("Spülmaschine ausräumen", .aufraeumen, 341, 320), ("Schränke", .aufraeumen, 402, 408),
            ("Einkäufe verstauen", .aufraeumen, nil, 295), ("Tisch abwischen", .putzen, 150, 125),
            ("Herd", .putzen, 640, 581), ("Spüle", .putzen, 262, 270),
            ("Arbeitsfläche", .putzen, 215, 192), ("Kräuter kürzen", .kuerzen, 200, 180),
        ]
        records = [RunRecord(
            datum: Calendar.current.date(byAdding: .day, value: -4, to: .now) ?? .now,
            gesamt: 2472, delta: -134,
            items: items.map { .init(name: $0.0, kategorie: $0.1, ziel: $0.2, ist: $0.3) }
        )]
    }
}
