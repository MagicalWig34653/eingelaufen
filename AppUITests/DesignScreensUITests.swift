import XCTest

/// Pictures and accessibility audit of assignment, history and settings in the track design. The caller sets the
/// text size via `simctl ui`; `SCREENSHOT_TAG` switches light and dark.
final class DesignScreensUITests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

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

    /// Cut-off text and weak contrast of anything fully on screen fail the run. Everything else is printed (`AUDIT`
    /// lines): "Dynamic Type partially unsupported" comes from the size caps on headlines and buttons, on purpose.
    /// Contrast without an element or of rows under the translucent bars measures the blur, not the text.
    @MainActor
    private func audit(_ app: XCUIApplication, _ screen: String) {
        let window = app.windows.firstMatch.frame
        let top = app.navigationBars.firstMatch.exists ? app.navigationBars.firstMatch.frame.maxY : window.height * 0.12
        let bottom = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : window.height * 0.9
        do {
            try app.performAccessibilityAudit { issue in
                let frame = issue.element?.frame
                print("AUDIT \(screen): \(issue.compactDescription) | \(issue.element?.label ?? "-") | \(frame.map { "\($0)" } ?? "-")")
                let fullyVisible = frame.map { $0.minY >= top && $0.maxY <= bottom } ?? false
                let counts = issue.auditType == .textClipped || issue.auditType == .contrast
                return !(counts && fullyVisible)
            }
        } catch {
            XCTFail("Audit of \(screen) did not run: \(error)")
        }
    }
}
