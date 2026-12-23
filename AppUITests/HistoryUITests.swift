import XCTest

/// Verlauf (SPEC S06, M9.1) Ende zu Ende. Bestand „history“: Canyon Endurace mit montierter Kette, Laufschuhe Pegasus.
/// Neueste zuerst: Schuhe gereinigt (10.11.), Fahrt ohne Distanz (9.11.), Reifen Conti durch Reifen Schwalbe ersetzt
/// (7.11.), Lauf 7,5 km (5.11.), Kette geschmiert (4.11.), Fahrt 42,3 km (3.11.), Kette und Reifen Conti eingebaut (1.11.).
@MainActor
final class HistoryUITests: XCTestCase {
    private func openHistory() -> XCUIApplication {
        let app = launch("history")
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        XCTAssertTrue(app.element(id: "historyList").waitForExistence(timeout: 8))
        return app
    }

    private func choose(_ app: XCUIApplication, _ picker: String, _ option: String) {
        app.buttons["historyFilter"].tapWhenReady()
        app.buttons[picker].tapWhenReady()
        app.buttons[option].tapWhenReady()
        app.buttons["filterDone"].tapWhenReady()
        XCTAssertTrue(app.buttons["filterDone"].waitForNonExistence(timeout: 5))
    }

    /// Sport and event type are chips above the timeline.
    private func chip(_ app: XCUIApplication, _ id: String) {
        let chip = app.buttons["historyChip.\(id)"]
        XCTAssertTrue(chip.waitForExistence(timeout: 8), "chip \(id)")
        // The row scrolls sideways: drag it until the chip is fully on screen.
        for _ in 0..<4 where chip.frame.minX < 0 || chip.frame.maxX > app.frame.width {
            let y = chip.frame.midY, origin = app.coordinate(withNormalizedOffset: .zero)
            let toLeft = chip.frame.maxX > app.frame.width
            origin.withOffset(CGVector(dx: app.frame.width * (toLeft ? 0.85 : 0.15), dy: y))
                .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: app.frame.width * (toLeft ? 0.25 : 0.75), dy: y)))
        }
        chip.tap()
    }

    private func reset(_ app: XCUIApplication) {
        app.buttons["historyFilterReset"].tapWhenReady()
        XCTAssertTrue(app.buttons["historyFilterReset"].waitForNonExistence(timeout: 5))
    }

    private func shows(_ app: XCUIApplication, _ text: String, _ message: String = "", line: UInt = #line) {
        XCTAssertTrue(app.element(labelContaining: text).waitForExistence(timeout: 8), "\(text) fehlt. \(message)", line: line)
    }

    private func row(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.buttons[id].firstMatch }

    func testTimelineMixesActivitiesAndMaintenanceNewestFirst() {
        let app = openHistory()
        let cleaned = row(app, "maintenanceRow.cleaned"), ride = row(app, "activityRow.Canyon Endurace"),
            swap = row(app, "maintenanceRow.partReplaced")
        for element in [cleaned, ride, swap] { XCTAssertTrue(element.waitForExistence(timeout: 8), "\(element)") }
        XCTAssertLessThan(cleaned.frame.minY, ride.frame.minY, "10.11. steht über 9.11.")
        XCTAssertLessThan(ride.frame.minY, swap.frame.minY, "9.11. steht über 7.11.")
        shows(app, "3 Aktivitäten · 2 Wartungen · 3 Teilewechsel")
        shows(app, "49,8 km (unvollständig)", "Eine Fahrt hat keine Distanz")

        // Eine Wartung führt zu ihrem Gegenstand.
        cleaned.tap()
        XCTAssertTrue(app.navigationBars["Laufschuhe Pegasus"].waitForExistence(timeout: 8))
    }

    func testEveryFilterChangesListAndSums() {
        let app = openHistory()

        chip(app, "running")
        XCTAssertTrue(app.buttons["historyChip.running"].isSelected)
        XCTAssertTrue(row(app, "activityRow.Canyon Endurace").waitForNonExistence(timeout: 5), "Radfahrten sind ausgeblendet")
        shows(app, "1 Aktivität · 1 Wartung")
        shows(app, "7,5 km")
        XCTAssertTrue(row(app, "maintenanceRow.cleaned").exists)
        chip(app, "all")

        choose(app, "filterGear", "Kette")
        shows(app, "2 Aktivitäten · 1 Wartung · 1 Teilewechsel", "Die Fahrten mit montierter Kette zählen mit")
        shows(app, "42,3 km (unvollständig)")
        XCTAssertTrue(row(app, "maintenanceRow.cleaned").waitForNonExistence(timeout: 5))
        XCTAssertTrue(row(app, "maintenanceRow.lubricated").exists)
        reset(app)

        chip(app, "maintenance")
        shows(app, "2 Wartungen")
        XCTAssertTrue(row(app, "activityRow.Canyon Endurace").waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.element(id: "historyDistance").exists, "Ohne Aktivitäten steht keine Distanz da, auch nicht 0")
        XCTAssertFalse(row(app, "maintenanceRow.partReplaced").exists)

        chip(app, "partChange")
        shows(app, "3 Teilewechsel")
        XCTAssertTrue(row(app, "maintenanceRow.partReplaced").exists)
        XCTAssertTrue(row(app, "maintenanceRow.lubricated").waitForNonExistence(timeout: 5))
        chip(app, "all")
        shows(app, "3 Aktivitäten · 2 Wartungen · 3 Teilewechsel")
    }

    /// „Wann wurde die Kette eingebaut oder getauscht?“ (SPEC S06 „Montagen und Austausche“).
    func testPartChangesNameThePartAndShowUpInItsHistory() {
        let app = openHistory()
        let swap = row(app, "maintenanceRow.partReplaced")
        XCTAssertTrue(swap.waitForExistence(timeout: 8))
        XCTAssertTrue(swap.label.contains("Reifen Conti ersetzt durch Reifen Schwalbe"), swap.label)

        choose(app, "filterGear", "Kette")
        shows(app, "solange das Teil eingebaut war", "Erklärt, warum Fahrten des Rads unter der Kette stehen")
        // Der Einbau ist der älteste Eintrag und steht unten.
        app.swipeUp()
        let installed = row(app, "maintenanceRow.partInstalled")
        XCTAssertTrue(installed.waitForExistence(timeout: 8), "Der Einbau der Kette steht in ihrem Verlauf")
        XCTAssertTrue(installed.label.contains("Kette eingebaut"), installed.label)
        XCTAssertTrue(installed.label.contains("Canyon Endurace"), "Wo eingebaut: \(installed.label)")
        XCTAssertFalse(swap.exists, "Der Reifentausch betrifft die Kette nicht")
        app.swipeDown()
        reset(app)

        choose(app, "filterGear", "Reifen Schwalbe")
        XCTAssertTrue(swap.waitForExistence(timeout: 8), "Der Austausch steht auch im Verlauf des neuen Teils")
    }

    func testEmptyFilterResultExplainsAndLeadsBack() {
        let app = openHistory()
        // Der Bestand liegt fest im November 2026, die letzten 7 Tage sind seither immer leer.
        choose(app, "filterPeriod", "Letzte 7 Tage")
        shows(app, "Keine Treffer")
        shows(app, "Letzte 7 Tage", "Der Zustand nennt den Filter")
        XCTAssertFalse(app.element(id: "historyDistance").exists)
        app.buttons["historyEmptyReset"].tapWhenReady()
        XCTAssertTrue(row(app, "maintenanceRow.cleaned").waitForExistence(timeout: 8))
        XCTAssertFalse(app.element(labelContaining: "Keine Treffer").exists)
    }

    func testDeletingTheFilteredGearDropsTheGearFilter() {
        let app = openHistory()
        choose(app, "filterGear", "Laufschuhe Pegasus")
        row(app, "maintenanceRow.cleaned").tapWhenReady()
        app.tapRevealed(app.buttons["detailDelete"])
        app.sheets.firstMatch.buttons["confirmDeleteGear"].firstMatch.tapWhenReady()
        XCTAssertTrue(row(app, "activityRow.Canyon Endurace").waitForExistence(timeout: 8),
                      "Der Verlauf zeigt wieder alles statt eines Filters auf Gelöschtes")
        XCTAssertFalse(app.buttons["historyFilterReset"].exists)
    }
}
