import XCTest
@testable import Chorion

@MainActor
final class StoreTests: XCTestCase {
    private var folder: URL!

    override func setUp() async throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() async throws { try FileManager.default.removeItem(at: folder) }

    private func make(temporary: Bool = false, times: [Int] = [100, 100, 100]) -> (Store, UUID, [UUID]) {
        let l = ChoreList(name: "Küche", icon: "refrigerator.fill", temporary: temporary)
        let cs = ["A", "B", "C"].map { Chore(name: $0, listID: l.id) }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: .now)!
        let entries = cs.flatMap { c in times.map { Entry(choreID: c.id, date: yesterday, seconds: $0) } }
        return (Store(folder: folder, snapshot: Snapshot(lists: [l], chores: cs, entries: entries)), l.id, cs.map(\.id))
    }

    func testListGoesStraightToTheNextChore() {
        let (s, list, ids) = make()
        s.startList(list)
        s.finish()
        XCTAssertEqual(s.session?.choreID, ids[1])
        XCTAssertEqual(s.session?.phase, .running)
        XCTAssertEqual(s.note?.result.choreID, ids[0])
        s.skip()
        XCTAssertEqual(s.session?.choreID, ids[2])
        s.finish()
        XCTAssertEqual(s.session?.phase, .summary)
        XCTAssertEqual(s.session?.results.map(\.choreID), [ids[0], ids[2]])
        s.leave()
        XCTAssertNil(s.session)
        XCTAssertEqual(s.open(in: list).map(\.id), [ids[1]])
        XCTAssertEqual(s.lists.count, 1)
    }

    func testUndoBringsTheLastChoreBack() {
        let (s, list, ids) = make()
        s.startList(list)
        s.finish()
        s.undoFinish()
        XCTAssertEqual(s.session?.choreID, ids[0])
        XCTAssertEqual(s.session?.results.count, 0)
        XCTAssertEqual(s.entries.count, 9)
        XCTAssertFalse(s.isDoneToday(ids[0]))
    }

    func testOneChoreShowsItsResultAndOffersTheNext() {
        let (s, _, ids) = make()
        s.start(ids[1])
        s.finish()
        XCTAssertEqual(s.session?.phase, .result)
        XCTAssertEqual(s.next?.id, ids[0])
        s.startNext()
        XCTAssertEqual(s.session?.choreID, ids[0])
        s.skip()
        XCTAssertNil(s.session)
    }

    func testCountdownNeedsThreeTimes() {
        let (s, _, ids) = make(times: [90, 400])
        XCTAssertNil(s.goal(ids[0]))
        s.start(ids[0]); s.finish(); s.leave()
        XCTAssertEqual(s.goal(ids[0]), 90)
    }

    func testTemporaryListGoesAwayOrStays() {
        let (s, list, ids) = make(temporary: true)
        for id in ids { s.start(id); s.finish(); if id != ids[2] { s.leave() } }
        XCTAssertEqual(s.session?.phase, .summary)
        s.leave(keepList: true)
        XCTAssertEqual(s.open(in: list).count, 3)
        for id in ids { s.start(id); s.finish(); s.leave() }
        XCTAssertTrue(s.lists.isEmpty)
        XCTAssertTrue(s.chores.isEmpty)
        XCTAssertEqual(s.entries.count, 15)
    }

    func testMoveKeepsTheOrderAfterARestart() {
        let (s, list, ids) = make()
        s.move(in: list, from: IndexSet(integer: 0), to: 3)
        XCTAssertEqual(s.open(in: list).map(\.id), [ids[1], ids[2], ids[0]])
        XCTAssertEqual(Store(folder: folder, snapshot: nil).open(in: list).map(\.id), [ids[1], ids[2], ids[0]])
    }

    func testPauseStopsTheTime() {
        let (s, _, ids) = make()
        s.start(ids[0]); s.toggle()
        XCTAssertEqual(s.session?.isPaused, true)
        XCTAssertEqual(s.session?.elapsed(at: .now.addingTimeInterval(500)), 0)
        s.toggle()
        XCTAssertEqual(s.session?.elapsed(at: .now.addingTimeInterval(50)), 50)
    }

    func testOldDataBecomesListsAndKeepsItsTimes() throws {
        let a = UUID(), b = UUID()
        let old = """
        {"handgriffe":[{"id":"\(a)","name":"Herd","kategorie":"Putzen","letzteDauer":600},{"id":"\(b)","name":"Tisch","kategorie":"Aufräumen"}],
         "run":{"id":"\(UUID())","gestartet":788000000,"items":[{"handgriffID":"\(b)","status":"erledigt","angesammelt":61.4},{"handgriffID":"\(a)","status":"offen","angesammelt":0}]},
         "records":[{"id":"\(UUID())","datum":780000000,"gesamt":700,"delta":5,"items":[{"id":"\(UUID())","name":"Herd","kategorie":"Putzen","ist":600},{"id":"\(UUID())","name":"Weg","kategorie":"Putzen","ist":50}]},
                    {"id":"\(UUID())","datum":770000000,"gesamt":2472,"delta":-134,"items":[\([320, 408, 295, 125, 581, 270, 192, 180].map { "{\"name\":\"Herd\",\"kategorie\":\"Putzen\",\"ist\":\($0)}" }.joined(separator: ","))]}]}
        """
        let file = folder.appendingPathComponent("chorion.json")
        try Data(old.utf8).write(to: file)
        let s = Store(folder: folder, snapshot: nil)
        XCTAssertEqual(s.lists.map(\.name), ["Aufräumen", "Putzen"])
        XCTAssertEqual(s.times(a).map(\.seconds), [600])
        XCTAssertEqual(s.times(a).first?.date, Date(timeIntervalSinceReferenceDate: 780000000))
        XCTAssertEqual(s.times(b).map(\.seconds), [61])
        XCTAssertEqual(s.entries.count, 3)
        XCTAssertEqual(try Data(contentsOf: file), Data(old.utf8))
        // The second start reads the new file, not the old one again.
        s.delete(chore: a)
        XCTAssertEqual(Store(folder: folder, snapshot: nil).chores.map(\.id), [b])
    }

    func testOldTimesGoToTheRightTask() throws {
        let a = UUID(), b = UUID()
        let old = """
        {"handgriffe":[{"id":"\(a)","name":"Boden","kategorie":"Aufräumen"},{"id":"\(b)","name":"Boden","kategorie":"Putzen"}],
         "run":{"id":"\(UUID())","gestartet":788000000,"items":[{"handgriffID":"\(a)","status":"erledigt","angesammelt":0.5}]},
         "records":[{"id":"\(UUID())","datum":780000000,"gesamt":2472,"delta":-134,"items":[\((0..<8).map { "{\"name\":\"Boden\",\"kategorie\":\"Putzen\",\"ist\":\(300 + $0)}" }.joined(separator: ","))]}]}
        """
        try Data(old.utf8).write(to: folder.appendingPathComponent("chorion.json"))
        let s = Store(folder: folder, snapshot: nil)
        XCTAssertEqual(s.times(a).map(\.seconds), [1])
        XCTAssertEqual(s.times(b).count, 8)
    }

    func testTemporaryListStaysWhenTheNextChoreIsInIt() {
        let (s, list, ids) = make(temporary: true)
        for id in ids.dropLast() { s.start(id); s.finish(); s.leave() }
        s.start(ids[2])
        // "Als fertig speichern und wechseln" to a chore that is already done.
        s.finish(); s.leave(for: ids[0]); s.start(ids[0])
        XCTAssertEqual(s.chore(s.session?.choreID)?.id, ids[0])
        XCTAssertNotNil(s.list(list))
        s.finish(); s.leave()
        XCTAssertNil(s.list(list))
        s.start(ids[0])
        XCTAssertNil(s.session)
    }

    func testDeletedChoreCannotComeBack() {
        let (s, list, ids) = make()
        s.startList(list)
        s.finish()
        s.delete(chore: ids[0])
        XCTAssertNil(s.note)
        s.undoFinish()
        XCTAssertEqual(s.session?.choreID, ids[1])
    }

    func testSkippedLastChoreHasNoTime() {
        let (s, list, _) = make()
        s.startList(list)
        s.finish(); s.finish()
        s.skip()
        XCTAssertEqual(s.session?.phase, .summary)
        XCTAssertNil(s.session?.finishedSeconds)
    }

    func testTimesAndDaysAreWritten() {
        let d = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 8, minute: 1))!
        XCTAssertEqual(Fmt.hhmm(d), "08:01")
        XCTAssertEqual(Fmt.short(d), "3.12.")
        XCTAssertEqual(Fmt.weekday(d), "Do")
        XCTAssertEqual(Fmt.dur(3600), "1 Std")
        XCTAssertEqual(Fmt.dur(4320), "1 Std 12 Min")
        XCTAssertEqual(Fmt.min(20), "1 Min")
        XCTAssertEqual(Fmt.delta(-42), "\u{2212}0:42")
    }

    func testABrokenFileIsKept() throws {
        let file = folder.appendingPathComponent("chorion-2.json"), fm = FileManager.default
        // Twice in the same second: the second file must not get lost.
        for text in ["kaputt", "auch kaputt"] {
            try Data(text.utf8).write(to: file)
            XCTAssertTrue(Store(folder: folder, snapshot: nil).lists.isEmpty)
        }
        let kept = try fm.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix("chorion-2-unreadable") }
        XCTAssertEqual(Set(try kept.map { try String(contentsOf: folder.appendingPathComponent($0), encoding: .utf8) }), ["kaputt", "auch kaputt"])
    }

    func testABrokenFileThatCannotBeMovedIsNotOverwritten() throws {
        let file = folder.appendingPathComponent("chorion-2.json"), fm = FileManager.default
        try Data("kaputt".utf8).write(to: file)
        try fm.setAttributes([.immutable: true], ofItemAtPath: file.path)
        let s = Store(folder: folder, snapshot: nil)
        try fm.setAttributes([.immutable: false], ofItemAtPath: file.path)
        _ = s.save(list: ChoreList(name: "Küche", icon: ChoreList.icons[0]))
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "kaputt")
    }
}
