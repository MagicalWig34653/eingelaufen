import XCTest

/// Karte 91BB6798 („Hängt manchmal“): Bestand mit 1503 Aktivitäten, davon 804 offen (erfunden, Fixture „large“).
/// Gemessen wird je Schritt die längste Zeit, in der der Hauptthread der App nicht reagiert (`HangMonitor`, nur Debug).
final class ResponsivenessUITests: XCTestCase {

    /// Ab 250 ms meldet iOS einen Hänger.
    private let limit = 250

    @MainActor
    func testNoHangWithLargeStock() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", "large", "-UITestHangMonitor",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let inbox = app.first(id: "inboxLink")
        XCTAssertTrue(inbox.waitForExistence(timeout: 60), "Übersicht mit offenen Zuordnungen fehlt")
        XCTAssertTrue(app.element(labelContaining: "804 Aktivitäten").exists)

        var results: [(String, Int)] = []
        var run = 0
        func measure(_ name: String, _ action: () -> Void) {
            run += 1
            post("start")
            Thread.sleep(forTimeInterval: 0.3)
            action()
            Thread.sleep(forTimeInterval: 4)
            post("stop")
            let label = app.staticTexts["hangResult"]
            let done = expectation(for: NSPredicate(format: "label BEGINSWITH %@", "\(run):"), evaluatedWith: label)
            wait(for: [done], timeout: 30)
            let ms = Int(label.label.split(separator: ":").last ?? "") ?? Int.max
            print("MESSUNG UI \(name): \(ms) ms")
            results.append((name, ms))
        }
        /// Tippt auf die Mitte, ohne das Element nach Beginn der Messung noch einmal zu suchen.
        func tapPoint(of element: XCUIElement) -> XCUICoordinate {
            XCTAssertTrue(element.waitForExistence(timeout: 30), "Element fehlt: \(element)")
            let frame = element.frame
            return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        }

        let toInbox = tapPoint(of: inbox)
        measure("Posteingang öffnen") { toInbox.tap() }
        let confirm = tapPoint(of: app.buttons.matching(identifier: "inboxConfirm").firstMatch)
        measure("Vorschlag bestätigen") { confirm.tap() }
        let dismiss = tapPoint(of: app.buttons.matching(identifier: "inboxDismiss").firstMatch)
        measure("Nicht zuordnen") { dismiss.tap() }
        let back = tapPoint(of: app.navigationBars.buttons.element(boundBy: 0))
        measure("zurück zur Übersicht") { back.tap() }
        let history = tapPoint(of: app.tabBars.buttons["Verlauf"])
        measure("Verlauf öffnen") { history.tap() }
        let overview = tapPoint(of: app.tabBars.buttons["Übersicht"])
        measure("Übersicht öffnen") { overview.tap() }
        measure("Wechsel in den Vordergrund") {
            XCUIDevice.shared.press(.home)
            Thread.sleep(forTimeInterval: 2)
            app.activate()
        }
        XCTAssertTrue(app.element(labelContaining: "802 Aktivitäten").waitForExistence(timeout: 30), "Zwei Tipps haben nicht gebucht")
        let tooSlow = results.filter { $0.1 >= limit }
        XCTAssertTrue(tooSlow.isEmpty, "Hauptthread zu lange blockiert: \(tooSlow)")
    }

    private func post(_ name: String) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("de.linolaske.eingelaufen.uitest.hang.\(name)" as CFString), nil, nil, true)
    }
}
