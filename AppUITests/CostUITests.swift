import XCTest

/// Kosten (SPEC 8.5, M9.2) Ende zu Ende. Bestand „costs“: Canyon Endurace (1.299 € + 45 € Wartung, 100 km), Kette ohne
/// Kaufpreis (20 € Wartung, fährt mit), Laufschuhe (150 €, 7,5 km), Radschuhe (80 €, Fahrt ohne Distanz), Helm ohne Kosten.
@MainActor
final class CostUITests: XCTestCase {
    private func openCosts() -> XCUIApplication {
        let app = launch("costs")
        app.tapRevealed(app.buttons["costsLink"])
        XCTAssertTrue(app.element(id: "costsList").waitForExistence(timeout: 8))
        return app
    }

    /// Beträge tragen ein geschütztes Leerzeichen vor dem „€“.
    private func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    private func label(_ app: XCUIApplication, _ gear: String) -> String {
        let row = app.buttons["costRow.\(gear)"].firstMatch
        XCTAssertTrue(app.reveal(row), "Zeile \(gear) fehlt")
        return plain(row.label)
    }

    func testCostViewShowsTotalsAndCostPerKmOnlyWithMeasuredDistance() {
        let app = openCosts()
        XCTAssertTrue(app.element(id: "costsTotal").waitForExistence(timeout: 8))
        XCTAssertTrue(plain(app.element(id: "costsTotal").label).contains("1.594,00 €"), "Summe aller Kosten: \(app.element(id: "costsTotal").label)")

        let bike = label(app, "Canyon Endurace")
        XCTAssertTrue(bike.contains("1.364,00 €"), "Rad samt Kette: \(bike)")
        XCTAssertTrue(bike.contains("Teile 20,00 €"), bike)
        XCTAssertTrue(bike.contains("13,64 € pro km"), bike)

        let run = label(app, "Laufschuhe Pegasus")
        XCTAssertTrue(run.contains("20,00 € pro km"), run)

        let shoes = label(app, "Radschuhe")
        XCTAssertTrue(shoes.contains("80,00 €"), shoes)
        XCTAssertFalse(shoes.contains("€ pro km"), "Keine Zahl ohne vollständige Distanz: \(shoes)")
        XCTAssertTrue(shoes.contains("Distanz unvollständig"), shoes)

        let chain = label(app, "Kette")
        XCTAssertTrue(chain.contains("Teil von Canyon Endurace"), "Die Kette gehört zum Rad: \(chain)")
        XCTAssertTrue(chain.contains("ohne Kaufpreis"), chain)
        XCTAssertTrue(chain.contains("0,20 € pro km"), chain)

        app.swipeUp()
        XCTAssertTrue(app.staticTexts["1 Gegenstand ohne Kosten"].waitForExistence(timeout: 5), "Helm hat keine Kosten")
        XCTAssertFalse(app.buttons["costRow.Helm"].exists)
    }

    func testSportAndPeriodFiltersChangeTheSums() {
        let app = openCosts()
        app.buttons["costSport"].tapWhenReady()
        app.buttons["Laufen"].tapWhenReady()
        XCTAssertTrue(app.buttons["costRow.Laufschuhe Pegasus"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["costRow.Canyon Endurace"].waitForNonExistence(timeout: 5), "Räder sind ausgeblendet")
        XCTAssertTrue(plain(app.element(id: "costsTotal").label).contains("150,00 €"), app.element(id: "costsTotal").label)

        app.buttons["costSport"].tapWhenReady()
        app.buttons["Alle Sportarten"].tapWhenReady()
        app.buttons["costPeriod"].tapWhenReady()
        app.buttons["Letzte 7 Tage"].tapWhenReady()
        // Alle Kosten der Testdaten liegen im November: im Zeitraum bleibt nichts, mit Weg zurück.
        XCTAssertTrue(app.buttons["costFilterReset"].waitForExistence(timeout: 8), "Leerzustand mit Zurücksetzen")
        XCTAssertFalse(app.element(id: "costsTotal").exists)
        app.buttons["costFilterReset"].tap()
        XCTAssertTrue(plain(app.element(id: "costsTotal").label).contains("1.594,00 €"))
    }

    func testPartCostsAreIncludedInTheBikeDetail() {
        let app = launch("costs")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        XCTAssertTrue(app.reveal(app.element(id: "detailCostTotal")))
        let total = plain(app.element(id: "detailCostTotal").label)
        XCTAssertTrue(total.contains("1.364,00 €"), "Gesamt samt Teilen: \(total)")
        XCTAssertTrue(app.element(id: "detailCostTotal").label.contains("mit Teilen"), total)
        XCTAssertTrue(plain(app.element(id: "detailCostParts").label).contains("20,00 €"))
    }

    func testInvalidPurchasePriceShowsAMessage() {
        let app = launch("costs")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Helm"].tapWhenReady()
        app.tapRevealed(app.buttons["detailPurchasePrice"])
        let alert = app.alerts["Kaufpreis"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.textFields.firstMatch.tap()
        alert.textFields.firstMatch.typeText("1,2,3")
        alert.buttons["Speichern"].tap()
        XCTAssertTrue(app.alerts["Hinweis"].waitForExistence(timeout: 5), "Ungültiger Betrag braucht eine Meldung")
        XCTAssertTrue(app.alerts["Hinweis"].staticTexts["Bitte gib einen Betrag wie 129,90 ein."].exists)
    }

    func testEnteringAPurchasePriceAddsTheGearToTheCostView() {
        let app = launch("costs")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Helm"].tapWhenReady()
        app.tapRevealed(app.buttons["detailPurchasePrice"])
        let alert = app.alerts["Kaufpreis"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.textFields.firstMatch.tap()
        alert.textFields.firstMatch.typeText("49,90")
        alert.buttons["Speichern"].tap()
        XCTAssertTrue(app.element(id: "detailPurchaseValue").waitForExistence(timeout: 8), "Kaufpreis im Detail")
        XCTAssertTrue(plain(app.element(id: "detailPurchaseValue").label).contains("49,90 €"), app.element(id: "detailPurchaseValue").label)

        app.tabBars.buttons["Übersicht"].tapWhenReady()
        app.tapRevealed(app.buttons["costsLink"])
        XCTAssertTrue(app.element(id: "costsTotal").waitForExistence(timeout: 8))
        XCTAssertTrue(plain(app.element(id: "costsTotal").label).contains("1.643,90 €"), "Summe mit dem Helm: \(app.element(id: "costsTotal").label)")
        let helmet = label(app, "Helm")
        XCTAssertTrue(helmet.contains("49,90 €"), helmet)
        XCTAssertTrue(helmet.contains("keine Distanz"), helmet)
    }
}
