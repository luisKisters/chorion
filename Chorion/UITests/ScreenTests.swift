import XCTest

/// Opens every screen with the demo data, takes a picture, and uses the main flows.
@MainActor
final class ScreenTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    private func open(_ scene: String) {
        app.launchArguments = ["-demo", "-scene", scene]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func scenes(_ names: [(String, String)]) {
        for (scene, text) in names {
            open(scene)
            XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch.waitForExistence(timeout: 5), "\(scene): \(text)")
            Thread.sleep(forTimeInterval: 0.7)
            shot(scene)
        }
    }

    func testScenesLists() { scenes([("home", "Besuch am Samstag"), ("list", "Alle starten"), ("temp", "2 von 5 erledigt"), ("newlist", "Liste anlegen"), ("newchore", "Hinzufügen"), ("empty", "Womit willst du anfangen")]) }
    func testScenesTimer() { scenes([("timer", "üblich"), ("over", "+1:2"), ("watch", "Ab dem nächsten Mal"), ("next", "Zurück"), ("done", "Als Nächstes"), ("end", "Für nächstes Mal behalten")]) }
    func testScenesStats() { scenes([("stats", "So lange dauert es wirklich"), ("chore", "Schnellstes Mal"), ("mini", "Besuch am Samstag")]) }

    func testRunAList() {
        open("home")
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Wäsche'")).firstMatch.tap()
        app.buttons["Alle starten, 31 Min"].tap()
        XCTAssertTrue(app.staticTexts["1 von 3"].waitForExistence(timeout: 3))
        app.buttons["Fertig"].tap()
        XCTAssertTrue(app.staticTexts["2 von 3"].waitForExistence(timeout: 3))
        app.buttons["Zurück"].tap()
        XCTAssertTrue(app.staticTexts["1 von 3"].waitForExistence(timeout: 3))
        for _ in 0..<3 { app.buttons["Fertig"].tap(); Thread.sleep(forTimeInterval: 0.5) }
        XCTAssertTrue(app.staticTexts["Wäsche fertig"].waitForExistence(timeout: 3))
        shot("flow-summary")
        app.buttons["Fertig"].tap()
        XCTAssertTrue(app.staticTexts["Heute erledigt"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        shot("flow-finished")
    }

    func testAddListAndChore() {
        open("home")
        app.buttons["Neue Liste"].tap()
        XCTAssertTrue(app.buttons["Liste anlegen"].waitForExistence(timeout: 3))
        app.typeText("Keller")
        app.buttons["Liste anlegen"].tap()
        XCTAssertTrue(app.buttons["Aufgabe hinzufügen"].waitForExistence(timeout: 3))
        app.buttons["Aufgabe hinzufügen"].tap()
        XCTAssertTrue(app.buttons["Hinzufügen"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        app.typeText("Regal aufbauen\n")
        XCTAssertTrue(app.buttons["Regal aufbauen"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        shot("flow-new")
        app.buttons["Regal aufbauen starten"].tap()
        XCTAssertTrue(app.staticTexts["Noch 3 Mal, dann mit Countdown"].waitForExistence(timeout: 3))
        app.buttons["Verkleinern"].tap()
        XCTAssertTrue(app.buttons["Timer öffnen"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        shot("flow-mini")
    }

    func testLiveActivity() {
        open("next")
        XCTAssertTrue(app.buttons["Zurück"].waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        shot("live-island")
        let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.002)).press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.8)))
        Thread.sleep(forTimeInterval: 1.5)
        shot("live-lock")
        XCTAssertTrue(board.staticTexts["Küche, 3 von 6"].exists, "The lock screen shows an old state")
        let done = board.buttons["Fertig"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        done.tap()
        XCTAssertTrue(board.staticTexts["Küche, 4 von 6"].waitForExistence(timeout: 5))
        shot("live-next")
    }

    func testMoveAChore() {
        open("list")
        let first = app.buttons["Spülmaschine ausräumen"], third = app.buttons["Herd putzen"]
        XCTAssertTrue(first.waitForExistence(timeout: 3))
        first.press(forDuration: 0.8, thenDragTo: third, withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 0.6)
        shot("flow-moved")
        XCTAssertGreaterThan(first.frame.minY, app.buttons["Arbeitsfläche abwischen"].frame.minY)
    }

    func testStartWhileAnotherRuns() {
        open("mini")
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Bad'")).firstMatch.tap()
        app.buttons["Dusche putzen starten"].tap()
        XCTAssertTrue(app.buttons["Als fertig speichern und wechseln"].waitForExistence(timeout: 3))
        shot("flow-switch")
        app.buttons["Als fertig speichern und wechseln"].tap()
        XCTAssertTrue(app.staticTexts["Dusche putzen"].waitForExistence(timeout: 3))
        app.buttons["Abbrechen"].tap()
        XCTAssertTrue(app.buttons["Dusche putzen starten"].waitForExistence(timeout: 3))
    }
}
