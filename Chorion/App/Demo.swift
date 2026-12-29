#if DEBUG
import Foundation

/// The invented data of the mockup, for screenshots and tests. Start the app with `-demo`, or `-demo -scene list`.
/// Nothing is saved.
enum Demo {
    static let isOn = ProcessInfo.processInfo.arguments.contains("-demo")
    static var scene: String? {
        let a = ProcessInfo.processInfo.arguments
        return a.firstIndex(of: "-scene").flatMap { $0 + 1 < a.count ? a[$0 + 1] : nil }
    }

    /// name, seconds 24 weeks ago, seconds now, measured about every n days, last time n days ago
    private typealias Row = (String, Double, Double, Int, Int?)
    private static let data: [(String, String, [Row])] = [
        ("Küche", "refrigerator.fill", [("Spülmaschine ausräumen", 350, 285, 2, 2), ("Arbeitsfläche abwischen", 200, 190, 2, 1), ("Herd putzen", 690, 585, 5, 6),
                                        ("Spüle schrubben", 260, 255, 4, 3), ("Kühlschrank aussortieren", 700, 760, 14, 16), ("Müll rausbringen", 170, 175, 3, 2)]),
        ("Bad", "shower.fill", [("Dusche putzen", 560, 540, 7, 9), ("Waschbecken und Spiegel", 380, 350, 4, 3), ("WC putzen", 330, 300, 4, 4), ("Handtücher wechseln", 130, 125, 7, 5)]),
        ("Wäsche", "washer.fill", [("Waschmaschine füllen", 260, 235, 4, 4), ("Wäsche aufhängen", 620, 650, 4, 3), ("Wäsche zusammenlegen", 1150, 940, 5, 6)]),
        ("Wohnzimmer", "sofa.fill", [("Staubsaugen", 1180, 1090, 6, 7), ("Staub wischen", 540, 555, 10, 8), ("Pflanzen gießen", 340, 330, 5, 5), ("Fenster putzen", 1500, 1440, 30, 12),
                                     ("Glühbirne im Flur wechseln", 0, 0, 1, nil), ("Kräuter auf dem Balkon zurückschneiden", 0, 0, 21, nil)]),
    ]
    private static let visit: [(String, Int, Int, Bool)] = [("Gästebett beziehen", 420, 4, false), ("Flur aufräumen", 510, 4, false), ("Gläser und Kerzen hinstellen", 190, 3, false),
                                                            ("Gästehandtücher rauslegen", 80, 3, true), ("Getränke kalt stellen", 150, 3, true)]

    static func snapshot() -> Snapshot {
        if scene == "empty" { return Snapshot() }
        var s = Snapshot(), seed = 7
        func rnd() -> Double { seed = seed * 16807 % 2_147_483_647; return Double(seed) / 2_147_483_647 }
        let cal = Calendar.current, noon = cal.date(bySettingHour: 0, minute: 0, second: 1, of: .now)!
        func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: -n, to: noon)! }
        for (name, icon, rows) in data {
            let l = ChoreList(name: name, icon: icon)
            s.lists.append(l)
            for (n, from, to, every, last) in rows {
                let c = Chore(name: n, listID: l.id)
                s.chores.append(c)
                guard var d = last else { continue }
                while d < (n == "Fenster putzen" ? 60 : 170) {
                    let p = 1 - Double(d) / 170, odd = rnd() > 0.93 ? 1.35 : 1
                    s.entries.append(Entry(choreID: c.id, date: day(d), seconds: Int(((from + (to - from) * p) * (1 + (rnd() - 0.5) * 0.3) * odd).rounded())))
                    d += max(1, every + Int(((rnd() - 0.45) * Double(every) * 0.6).rounded()))
                }
            }
        }
        let l = ChoreList(name: "Besuch am Samstag", icon: "person.2.fill", temporary: true)
        s.lists.append(l)
        for (n, sec, times, done) in visit {
            let c = Chore(name: n, listID: l.id, done: done)
            s.chores.append(c)
            for i in 0..<times { s.entries.append(Entry(choreID: c.id, date: day(done && i == 0 ? 1 : 26 + i * 33), seconds: sec + [12, -18, 25, -6][i])) }
        }
        return s
    }

    @MainActor
    static func open(_ store: Store, _ router: Router) {
        func list(_ n: String) -> ChoreList { store.lists.first { $0.name == n }! }
        func chore(_ n: String) -> Chore { store.chores.first { $0.name == n }! }
        /// The kitchen runs, "Herd putzen" is the second chore, and `left` seconds are left.
        func run(left: Int, alone: Bool = false) {
            let herd = chore("Herd putzen").id
            if alone { store.start(herd) } else { store.startList(list("Küche").id) }
            store.demo { s in
                if !alone {
                    var q = s.session!.queue.filter { $0 != herd }
                    q.insert(herd, at: 1)
                    s.session!.queue = q; s.session!.choreID = herd; s.session!.goal = store.goal(herd)
                }
                s.session!.collected = TimeInterval(s.session!.goal! - left)
            }
            router.timerOpen = true
        }
        switch scene {
        case "list": router.path = [list("Küche").id]
        case "temp": router.path = [list("Besuch am Samstag").id]
        case "newlist": router.sheet = .newList
        case "newchore": router.path = [list("Wohnzimmer").id]; router.sheet = .newChore(list("Wohnzimmer").id)
        case "timer": run(left: 412)
        case "over": run(left: -80)
        case "next": run(left: 41); store.finish()
        case "done": run(left: 41, alone: true); store.finish()
        case "watch": store.start(chore("Fenster putzen").id); store.demo { $0.session!.collected = 252 }; router.timerOpen = true
        case "end":
            store.startList(list("Besuch am Samstag").id)
            for s in [393.0, 540, 171] { store.demo { $0.session!.collected = s }; store.finish() }
            router.timerOpen = true
        case "stats": router.tab = .stats
        case "chore": router.tab = .stats; router.sheet = .chore(chore("Herd putzen").id)
        case "mini": run(left: 412); router.timerOpen = false
        default: break
        }
    }
}
#endif
