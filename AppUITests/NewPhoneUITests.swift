import XCTest

/// Moving to a new iPhone: the data is not part of the device backup, only the app's export brings it over.
/// Two separate runs around an uninstall (`.github/workflows/newphone.yml`), on the real on-disk store, so both are
/// skipped unless `NEWPHONE` is set.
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
        XCTAssertTrue(app.buttons["gear.Tennisschläger"].exists)
        shot(app, "5-new-iphone-restored")
    }
}
