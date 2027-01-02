import XCTest

/// Moving to a new iPhone: everything comes back with the iPhone backup, and reading Health again adds nothing twice.
/// The app's export still works too. Each pair runs around an uninstall (`scripts/newphone.sh`), on the real on-disk
/// store, so they are skipped unless `NEWPHONE` is set.
final class NewPhoneUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        try XCTSkipUnless(ProcessInfo.processInfo.environment["NEWPHONE"] != nil, "runs only around an uninstall")
    }

    @MainActor
    private func start(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = extra + ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        return app
    }

    /// Old iPhone: gear, four activities and Health connected. `scripts/newphone.sh` then keeps what a backup holds.
    @MainActor
    func testOldPhoneWithData() {
        let tag = screenshotTag()
        let app = start(["-UITestFixture", "phoneChange", "-UITestHealth", "phoneChange"])
        assertBike(app)
        shot(app, "1-old-iphone-bike-\(tag)")
        assertActivities(app, 4)
        shot(app, "2-old-iphone-history-\(tag)")
    }

    /// New iPhone, restored from that backup. Health hands out other IDs there and holds one ride recorded after the move.
    @MainActor
    func testNewPhoneFromBackup() {
        let tag = screenshotTag()
        let app = start(["-UITestHealth", "phoneChangeRestored"])
        // Only the ride recorded after the move is new and waits for a gear; nothing old is asked about again.
        let inbox = app.buttons["inboxLink"]
        XCTAssertTrue(app.reveal(inbox), "The ride recorded after the move was read")
        XCTAssertTrue(inbox.label.contains("1 Aktivität wartet"), inbox.label)
        XCTAssertFalse(app.staticTexts["onboardingStep"].exists)
        assertBike(app)
        shot(app, "3-new-iphone-bike-\(tag)")
        assertActivities(app, 5)
        shot(app, "4-new-iphone-history-\(tag)")
    }

    /// 31 + 42,3 + 12 km, the same before and after the move.
    @MainActor
    private func assertBike(_ app: XCUIApplication) {
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        let distance = app.staticTexts["usageDistance"].firstMatch
        XCTAssertTrue(distance.waitForExistence(timeout: 15))
        XCTAssertTrue(distance.label.contains("85,3"), distance.label)
    }

    @MainActor
    private func assertActivities(_ app: XCUIApplication, _ count: Int) {
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        let counts = app.element(id: "historyCounts")
        XCTAssertTrue(counts.waitForExistence(timeout: 15))
        XCTAssertTrue(counts.label.hasPrefix("\(count) Aktivitäten"), counts.label)
    }

    @MainActor
    func testOldPhoneExports() {
        let app = start(["-UITestFixture", "basic"])
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        XCTAssertTrue(app.buttons["gear.Canyon Endurace"].waitForExistence(timeout: 15))
        shot(app, "1-old-iphone-gear")
        app.buttons["settingsButton"].tapWhenReady()
        app.tapRevealed(app.buttons["exportBackup"])
        shot(app, "2-old-iphone-export")
        app.sheets.firstMatch.buttons["exportConfirm"].firstMatch.tapWhenReady()
        saveInFilesPicker(app)
        XCTAssertTrue(app.navigationBars["Einstellungen"].waitForExistence(timeout: 15))
    }

    @MainActor
    func testNewPhoneImports() {
        let app = start()
        XCTAssertTrue(app.staticTexts["onboardingStep"].waitForExistence(timeout: 15), "A fresh install starts with onboarding")
        app.buttons["onboardingNext"].tapWhenReady()
        app.buttons["onboardingHealthLater"].tapWhenReady()
        app.buttons["onboardingFirstGearLater"].tapWhenReady()
        XCTAssertTrue(app.buttons["addFirstGear"].waitForExistence(timeout: 8), "Nothing came over by itself")
        shot(app, "3-new-iphone-empty")

        app.buttons["settingsButton"].tapWhenReady()
        app.tapRevealed(app.buttons["importBackup"])
        openFromFilesPicker(app)
        XCTAssertTrue(app.navigationBars["Vorschau"].waitForExistence(timeout: 30))
        shot(app, "4-new-iphone-import-preview")
        app.buttons["restoreConfirm"].tapWhenReady()
        XCTAssertTrue(app.navigationBars["Einstellungen"].waitForExistence(timeout: 15))
        app.buttons["settingsDone"].tapWhenReady()
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        XCTAssertTrue(app.buttons["gear.Canyon Endurace"].waitForExistence(timeout: 8), "Restored by the import")
        XCTAssertTrue(app.reveal(app.buttons["gear.Tennisschläger"]), "Every gear came over")
        shot(app, "5-new-iphone-restored")
    }
}
