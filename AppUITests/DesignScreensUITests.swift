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

    /// Totals with a missing distance: the qualifier must not be hyphenated (light and dark: ScreenshotUITests).
    @MainActor
    func testIncompleteTotals() {
        let tag = screenshotTag()
        let app = launch("history")
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        XCTAssertTrue(app.element(labelContaining: "49,8 km (unvollständig)").waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 1)
        shot(app, "\(tag)-history-incomplete")
    }

    /// Checked on the pictures of light and dark. The choice card is one element of relief, lane and name, so its
    /// contrast is measured across the drawing (the name is `Theme.text` on the panel). The Health footer shows all
    /// three lines and is still reported as cut off.
    private static let falsePositives: [(XCUIAccessibilityAuditType, String)] = [
        (.contrast, "Trailschuhe"),
        (.textClipped, "Eingelaufen liest nur Trainings"),
    ]

    /// Cut-off text and weak contrast of anything fully on screen fail the run. Everything else is printed (`AUDIT`
    /// lines): "Dynamic Type partially unsupported" comes from the size caps on headlines and buttons, on purpose.
    /// Contrast without an element or of rows under the translucent bars measures the blur, not the text.
    @MainActor
    private func audit(_ app: XCUIApplication, _ screen: String) {
        let window = app.windows.firstMatch.frame
        let barBottom = app.navigationBars.allElementsBoundByIndex.map(\.frame.maxY).max() ?? 0
        let top = max(barBottom, window.height * 0.14) // toolbar buttons float over the content
        let bottom = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : window.height * 0.9
        let visible = CGRect(x: 0, y: top, width: window.width, height: bottom - top)
        for attempt in 1...2 {
            do {
                try app.performAccessibilityAudit { issue in
                    let frame = issue.element?.frame
                    print("AUDIT \(screen): \(issue.compactDescription) | \(issue.element?.label ?? "-") | \(frame.map { "\($0)" } ?? "-")")
                    let counts = issue.auditType == .textClipped || issue.auditType == .contrast
                    let known = Self.falsePositives.contains { type, label in
                        issue.auditType == type && issue.element?.label.hasPrefix(label) == true
                    }
                    return !(counts && !known && frame.map(visible.contains) == true)
                }
                return
            } catch {
                // The audit sometimes runs out of time at the largest text size on slow machines.
                print("AUDIT \(screen): attempt \(attempt) did not complete | \(error.localizedDescription)")
            }
        }
        XCTFail("Accessibility audit of \(screen) did not complete, so nothing was checked")
    }
}
