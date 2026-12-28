import XCTest

/// Review pictures of the screens touched by the HIG fixes (card 2F4D91A0). Each test is one flow, so a failing one
/// does not cost the other pictures. Files only with TEST_RUNNER_SCREENSHOT_DIR.
final class HigFixScreenshotUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private var tag: String { ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light" }

    @MainActor
    private func settled(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 1.5) // reliefs render off the main thread
        shot(app, "\(tag)-hig-\(name)")
    }

    /// The quick actions scroll sideways: bring the bar on screen, then pull it until the button can be hit.
    @MainActor
    private func tapInBar(_ app: XCUIApplication, _ id: String) {
        XCTAssertTrue(app.reveal(app.buttons["ruleAdd"]) || app.buttons[id].waitForExistence(timeout: 8))
        let button = app.buttons[id]
        XCTAssertTrue(button.waitForExistence(timeout: 8), id)
        // Asking an off-screen button whether it is hittable fails the test, so look at its frame first.
        func inReach() -> Bool {
            app.frame.contains(CGPoint(x: button.frame.midX, y: button.frame.midY)) && button.isHittable
        }
        for _ in 0..<10 where !inReach() {
            let width = app.frame.width, middle = button.frame.midY
            if middle < app.frame.height * 0.2 || middle > app.frame.height * 0.8 {
                app.drag(by: middle - app.frame.height / 2)
                continue
            }
            let toTheRight = button.frame.midX > width / 2
            let origin = app.coordinate(withNormalizedOffset: .zero)
            origin.withOffset(CGVector(dx: width * (toTheRight ? 0.85 : 0.15), dy: middle))
                .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: width * (toTheRight ? 0.25 : 0.75), dy: middle)),
                       withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        button.tapWhenReady()
    }

    /// A save that fails says so (the store refuses in this launch).
    @MainActor
    func testFailedSaveScreen() {
        let app = launch("maintenance", extra: ["-UITestFailSave"])
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        tapInBar(app, "quick.repaired")
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 8))
        settled(app, "18-save-failed")
    }

    @MainActor
    func testOverviewScreens() {
        var app = launch("empty")
        XCTAssertTrue(app.buttons["addFirstGear"].waitForExistence(timeout: 10))
        settled(app, "1-empty-overview")
        app.terminate()

        app = launch("basic")
        XCTAssertTrue(app.staticTexts["overviewHeadline"].waitForExistence(timeout: 10))
        settled(app, "2-overview-without-limits")
    }

    @MainActor
    func testMaintenanceScreens() {
        let app = launch("maintenance")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        app.buttons["quick.repaired"].tapWhenReady()
        XCTAssertTrue(app.buttons["undoMaintenance"].waitForExistence(timeout: 8))
        settled(app, "3-saved-with-undo")
        app.tapRevealed(app.buttons["maintenanceEvent.repaired"])
        XCTAssertTrue(app.textFields["maintenanceCost"].waitForExistence(timeout: 8))
        settled(app, "4-edit-entry")
        app.tapRevealed(app.buttons["maintenanceDelete"])
        XCTAssertTrue(app.alerts.buttons["Eintrag löschen"].firstMatch.waitForExistence(timeout: 8))
        settled(app, "5-delete-entry")
    }

    /// Tyre without any limit, as a part and on the bike page.
    @MainActor
    func testTyreScreens() {
        let app = launch("nested")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        settled(app, "6-gear-list")
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        XCTAssertTrue(app.buttons["component.Laufrad"].waitForExistence(timeout: 8))
        app.tapRevealed(app.buttons["component.Laufrad"])
        XCTAssertTrue(app.buttons["component.Reifen"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.reveal(app.buttons["component.Reifen"]))
        settled(app, "7-parts-with-tyre")
        app.buttons["component.Reifen"].tap()
        XCTAssertTrue(app.staticTexts["detailName"].waitForExistence(timeout: 8))
        settled(app, "8-tyre-detail")
    }

    @MainActor
    func testAssignmentScreens() {
        let app = launch("inbox")
        app.tapRevealed(app.buttons["inboxLink"])
        XCTAssertTrue(app.buttons["inboxConfirm"].waitForExistence(timeout: 8))
        settled(app, "9-assignment")
    }

    /// Every filled button that is not covered above.
    @MainActor
    func testFilledButtons() {
        var app = launch("fresh")
        XCTAssertTrue(app.buttons["onboardingNext"].waitForExistence(timeout: 10))
        settled(app, "10-onboarding")
        app.buttons["onboardingNext"].tap()
        XCTAssertTrue(app.buttons["onboardingHealthConnect"].waitForExistence(timeout: 8))
        settled(app, "11-onboarding-health")
        app.buttons["onboardingHealthLater"].tap()
        XCTAssertTrue(app.buttons["onboardingChooseTemplate"].waitForExistence(timeout: 8))
        settled(app, "12-onboarding-template")
        app.terminate()

        app = launch("empty")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        settled(app, "13-empty-gear")
        app.tabBars.buttons["Verlauf"].tap()
        settled(app, "14-empty-history")
        app.terminate()

        app = launch("maintenance")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        tapInBar(app, "quick.inspected")
        XCTAssertTrue(app.buttons["inspectionSave"].waitForExistence(timeout: 8))
        settled(app, "15-check-sheet")
        app.buttons["inspectionCancel"].tap()
        tapInBar(app, "quick.custom")
        let notes = app.descendants(matching: .any)["maintenanceNotes"]
        notes.tapWhenReady()
        notes.typeText("Zug")
        settled(app, "16-form-save-enabled")
    }

    @MainActor
    func testCostScreens() {
        let app = launch("basic")
        app.tapRevealed(app.buttons["costsLink"])
        XCTAssertTrue(app.element(id: "costsList").waitForExistence(timeout: 10))
        settled(app, "17-costs-empty")
    }
}
