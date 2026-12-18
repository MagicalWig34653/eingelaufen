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

    private func label(_ app: XCUIApplication, _ gear: String) -> String {
        let row = app.buttons["costRow.\(gear)"].firstMatch
        XCTAssertTrue(app.reveal(row), "Zeile \(gear) fehlt")
        return row.label
    }

    func testCostViewShowsTotalsAndCostPerKmOnlyWithMeasuredDistance() {
        let app = openCosts()
        XCTAssertTrue(app.element(labelContaining: "1.594,00 €").waitForExistence(timeout: 8), "Summe aller Kosten")

        let bike = label(app, "Canyon Endurace")
        XCTAssertTrue(bike.contains("1.344,00 €"), bike)
        XCTAssertTrue(bike.contains("13,44 € pro km"), bike)

        let run = label(app, "Laufschuhe Pegasus")
        XCTAssertTrue(run.contains("20,00 € pro km"), run)

        let shoes = label(app, "Radschuhe")
        XCTAssertTrue(shoes.contains("80,00 €"), shoes)
        XCTAssertFalse(shoes.contains("pro km"), "Keine Zahl ohne vollständige Distanz: \(shoes)")
        XCTAssertTrue(shoes.contains("keine Distanz"), shoes)

        let chain = label(app, "Kette")
        XCTAssertTrue(chain.contains("ohne Kaufpreis"), chain)
        XCTAssertTrue(chain.contains("0,20 € pro km"), chain)

        XCTAssertTrue(app.element(labelContaining: "1 Gegenstand ohne Kosten").exists, "Helm hat keine Kosten")
        XCTAssertFalse(app.buttons["costRow.Helm"].exists)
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
        XCTAssertTrue(app.element(labelContaining: "49,90 €").waitForExistence(timeout: 8), "Kaufpreis im Detail")

        app.tabBars.buttons["Übersicht"].tapWhenReady()
        app.tapRevealed(app.buttons["costsLink"])
        XCTAssertTrue(app.element(labelContaining: "1.643,90 €").waitForExistence(timeout: 8), "Summe mit dem Helm")
        let helmet = label(app, "Helm")
        XCTAssertTrue(helmet.contains("49,90 €"), helmet)
        XCTAssertTrue(helmet.contains("keine Distanz"), helmet)
    }
}
