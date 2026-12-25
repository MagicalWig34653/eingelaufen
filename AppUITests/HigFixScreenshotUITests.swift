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
        app.tapRevealed(app.staticTexts["maintenanceEvent.repaired"])
        XCTAssertTrue(app.textFields["maintenanceCost"].waitForExistence(timeout: 8))
        settled(app, "4-edit-entry")
        app.tapRevealed(app.buttons["maintenanceDelete"])
        XCTAssertTrue(app.buttons["maintenanceDeleteConfirm"].waitForExistence(timeout: 8))
        settled(app, "5-delete-entry")
    }

    /// Tyre without any limit, as a part and on the bike page.
    @MainActor
    func testTyreScreens() {
        let app = launch("nested")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        settled(app, "6-gear-list")
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        XCTAssertTrue(app.buttons["component.Laufradsatz"].waitForExistence(timeout: 8))
        app.tapRevealed(app.buttons["component.Laufradsatz"])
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
        app.tapRevealed(app.buttons["quick.inspected"])
        XCTAssertTrue(app.buttons["inspectionSave"].waitForExistence(timeout: 8))
        settled(app, "15-check-sheet")
        app.buttons["inspectionCancel"].tap()
        app.tapRevealed(app.buttons["quick.custom"])
        let notes = app.descendants(matching: .any)["maintenanceNotes"]
        notes.tapWhenReady()
        notes.typeText("Zug")
        settled(app, "16-form-save-enabled")
    }

    @MainActor
    func testCostScreens() {
        let app = launch("basic")
        app.tapRevealed(app.buttons["costsLink"])
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 8))
        settled(app, "17-costs-empty")
    }
}
