import XCTest

/// The overview in the track design, end to end: headline, lanes, list, and a lane that opens its part.
final class OverviewDesignUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testTrackShowsWhatToCheckAndOpensThePart() {
        let app = launch("design")
        let headline = app.staticTexts["overviewHeadline"]
        XCTAssertTrue(headline.waitForExistence(timeout: 10))
        XCTAssertEqual(headline.label, "Rennrad, Kette: schmieren")
        XCTAssertEqual(app.element(id: "trackCount").label.contains("3"), true, app.element(id: "trackCount").label)
        let lane = app.buttons["lane.1"]
        XCTAssertTrue(lane.exists)
        XCTAssertTrue(lane.label.contains("Schmieren, 312 km seit dem letzten Mal"), lane.label)
        XCTAssertTrue(app.reveal(app.buttons["inboxLink"]))
        XCTAssertTrue(app.reveal(app.element(id: "hint.Blaue Laufschuhe")))
        XCTAssertTrue(app.element(id: "hint.Blaue Laufschuhe").label.contains("Bald prüfen, noch 45 km"))
        app.element(id: "hint.Blaue Laufschuhe").tap()
        XCTAssertTrue(app.element(id: "detailName").waitForExistence(timeout: 8))
        app.navigationBars.buttons.firstMatch.tap()
        // The lane itself is a button too: tap the outer lane at its left bend.
        let outer = app.buttons["lane.1"]
        XCTAssertTrue(outer.waitForExistence(timeout: 8))
        for _ in 0..<2 { app.swipeDown() } // back to the top; the lane's centre is the empty infield, so not "hittable"
        outer.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5)).tap()
        XCTAssertTrue(app.element(id: "detailName").waitForExistence(timeout: 8))
    }

    /// The call to act: not there without a limit, there when it is reached, gone after the maintenance.
    @MainActor
    func testDueStateAppearsAndDisappears() {
        var app = launch("basic")
        var headline = app.staticTexts["overviewHeadline"]
        XCTAssertTrue(headline.waitForExistence(timeout: 10))
        XCTAssertTrue(headline.label.hasSuffix(": Grenze festlegen"), headline.label)
        shot(app, "state-1-before")
        app.terminate()

        app = launch("maintenance")
        headline = app.staticTexts["overviewHeadline"]
        XCTAssertTrue(headline.waitForExistence(timeout: 10))
        XCTAssertEqual(headline.label, "Canyon Endurace, Kette: schmieren")
        Thread.sleep(forTimeInterval: 2)
        shot(app, "state-2-due")
        app.element(id: "hint.Kette").tap()
        app.tapRevealed(app.buttons["quick.lubricated"])
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(headline.waitForExistence(timeout: 10))
        expectation(for: NSPredicate(format: "label == %@", "Alles läuft rund"), evaluatedWith: headline)
        waitForExpectations(timeout: 10)
        Thread.sleep(forTimeInterval: 2)
        shot(app, "state-3-after")
    }

    /// Pictures for the review: light, dark and the largest text size (the caller sets the size via `simctl ui`).
    @MainActor
    func testOverviewScreens() {
        let tag = screenshotTag()
        let app = launch("design")
        XCTAssertTrue(app.staticTexts["overviewHeadline"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 2) // reliefs render off the main thread
        shot(app, "\(tag)-overview-1")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-overview-2")
    }
}
