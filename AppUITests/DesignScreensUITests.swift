import XCTest

/// Pictures and accessibility audit of assignment, history and settings in the track design. The caller sets the
/// text size via `simctl ui`; `SCREENSHOT_TAG` switches light and dark.
final class DesignScreensUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testScreens() {
        let tag = screenshotTag()
        let app = launch("design")
        XCTAssertTrue(app.staticTexts["overviewHeadline"].waitForExistence(timeout: 10))
        app.tapRevealed(app.buttons["inboxLink"])
        XCTAssertTrue(app.staticTexts["Womit warst du unterwegs?"].waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 2) // reliefs render off the main thread
        shot(app, "\(tag)-assignment-1")
        audit(app, "\(tag) assignment")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-assignment-2")
        app.navigationBars.buttons.firstMatch.tap()

        app.tabBars.buttons["Verlauf"].tapWhenReady()
        XCTAssertTrue(app.element(id: "historyList").waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-history-1")
        audit(app, "\(tag) history")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-history-2")

        app.swipeDown()
        app.buttons["settingsButton"].tapWhenReady()
        XCTAssertTrue(app.buttons["settingsDone"].waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-settings-1")
        audit(app, "\(tag) settings")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-settings-2")
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-settings-3")
    }

    /// Findings are printed (`AUDIT` lines) and judged by a person; they do not fail the picture run.
    @MainActor
    private func audit(_ app: XCUIApplication, _ screen: String) {
        try? app.performAccessibilityAudit { issue in
            print("AUDIT \(screen): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
            return true
        }
    }
}
