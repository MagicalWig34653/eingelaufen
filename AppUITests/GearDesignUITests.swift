import XCTest

/// Gear list, detail, shoe page and bike page in the track design, end to end.
final class GearDesignUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testListShoeAndBikePages() {
        let app = launch("design")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        let shoes = app.buttons["gear.Blaue Laufschuhe"]
        XCTAssertTrue(shoes.waitForExistence(timeout: 10))
        XCTAssertTrue(shoes.label.contains("Bald prüfen, noch 45 km"), shoes.label)
        let boots = app.buttons["gear.Alte Wanderschuhe"]
        XCTAssertTrue(app.reveal(boots))
        XCTAssertTrue(boots.label.contains("Nicht beurteilbar"), boots.label)
        boots.tap()
        XCTAssertTrue(app.element(id: "detailStanding").waitForExistence(timeout: 8))
        XCTAssertTrue(app.element(id: "detailStanding").label.contains("Nicht beurteilbar"))
        XCTAssertTrue(app.buttons["ruleAdd"].exists, "Set a limit right where it says that there is none")
        app.navigationBars.buttons.firstMatch.tap()

        app.tapRevealed(app.buttons["gear.Blaue Laufschuhe"])
        let standing = app.element(id: "detailStanding")
        XCTAssertTrue(standing.waitForExistence(timeout: 8))
        XCTAssertTrue(standing.label.contains("655 km"), standing.label)
        XCTAssertTrue(standing.label.contains("Bald prüfen, noch 45 km"), standing.label)
        app.openMore()
        XCTAssertTrue(app.buttons["detailRename"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["detailDelete"].exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.6)).tap()
        app.navigationBars.buttons.firstMatch.tap()

        app.tapRevealed(app.buttons["gear.Rennrad"])
        let chain = app.buttons["component.Kette"]
        XCTAssertTrue(chain.waitForExistence(timeout: 8))
        XCTAssertTrue(chain.label.contains("Schmieren"), chain.label)
        app.tapRevealed(chain)
        XCTAssertTrue(app.buttons["componentReplace.Kette"].waitForExistence(timeout: 8))
    }

    /// "Geprüft" asks for the next check in km; the page shows it and the distance on the shoe stays (card C17F13FB).
    @MainActor
    func testCheckAsksForNextDistanceAndShowsItOnTheShoe() {
        let app = launch("design")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Blaue Laufschuhe"].tapWhenReady()
        let standing = app.element(id: "detailStanding")
        XCTAssertTrue(standing.waitForExistence(timeout: 8))
        app.tapRevealed(app.buttons["quick.inspected"])
        let field = app.textFields["inspectionDistance"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "700", "Prefilled with the current step")
        for _ in 0..<8 { app.buttons["inspectionLess"].tap() }
        XCTAssertEqual(field.value as? String, "300")
        XCTAssertEqual(app.staticTexts["inspectionHint"].label, "Dann wieder bei 955 km.")
        app.buttons["inspectionSave"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
        let updated = NSPredicate(format: "label CONTAINS %@", "Prüfen bei 955 km")
        expectation(for: updated, evaluatedWith: standing)
        waitForExpectations(timeout: 8)
        XCTAssertTrue(standing.label.contains("655 km"), standing.label)
        XCTAssertTrue(standing.label.contains("noch 300 km"), standing.label)
    }

    /// Pictures for the review (the caller sets appearance and text size via `simctl ui`).
    @MainActor
    func testInspectionScreens() {
        let tag = screenshotTag()
        let app = launch("design")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Blaue Laufschuhe"].tapWhenReady()
        XCTAssertTrue(app.element(id: "detailStanding").waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 2) // reliefs render off the main thread
        shot(app, "\(tag)-shoe-before")
        XCTAssertTrue(app.reveal(app.buttons["quick.cleaned"]))
        // At large text sizes the button sits beside the screen in the horizontal row: drag the row until it shows.
        let check = app.buttons["quick.inspected"]
        let row = app.buttons["quick.cleaned"].frame.midY / app.frame.height
        for _ in 0..<6 where check.frame.midX > app.frame.width - 40 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: row))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: row)))
        }
        check.tap()
        let field = app.textFields["inspectionDistance"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        for _ in 0..<8 { app.buttons["inspectionLess"].tap() }
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-dialog")
        app.tapRevealed(app.buttons["inspectionSave"])
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
        for _ in 0..<3 { app.swipeDown() }
        Thread.sleep(forTimeInterval: 2)
        shot(app, "\(tag)-shoe-after")
    }

    /// Pictures for the review (the caller sets appearance and text size via `simctl ui`).
    @MainActor
    func testGearScreens() {
        let tag = screenshotTag()
        let app = launch("design")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        XCTAssertTrue(app.buttons["gear.Blaue Laufschuhe"].waitForExistence(timeout: 10))
        func page(_ name: String, swipes: Int) {
            Thread.sleep(forTimeInterval: 2) // reliefs render off the main thread
            shot(app, "\(tag)-\(name)-1")
            for i in 0..<swipes {
                app.swipeUp()
                Thread.sleep(forTimeInterval: 1.5)
                shot(app, "\(tag)-\(name)-\(i + 2)")
            }
            for _ in 0..<swipes { app.swipeDown() }
        }
        page("list", swipes: 1)
        app.tapRevealed(app.buttons["gear.Blaue Laufschuhe"])
        page("shoe", swipes: 2)
        app.navigationBars.buttons.firstMatch.tap()
        app.tapRevealed(app.buttons["gear.Rennrad"])
        page("bike", swipes: 2)
        app.tapRevealed(app.buttons["component.Kette"])
        page("part", swipes: 1)
        app.navigationBars.buttons.firstMatch.tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.tapRevealed(app.buttons["gear.Alte Wanderschuhe"])
        page("unrated", swipes: 0)
    }
}
