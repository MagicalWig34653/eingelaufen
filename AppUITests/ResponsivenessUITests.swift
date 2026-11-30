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
        let gearTab = tapPoint(of: app.tabBars.buttons["Ausrüstung"])
        measure("Ausrüstung öffnen") { gearTab.tap() }
        let bike = tapPoint(of: app.first(id: "gear.Canyon Endurace"))
        measure("Gegenstand öffnen") { bike.tap() }
        XCTAssertTrue(app.first(id: "detailName").waitForExistence(timeout: 10))
        let overviewAgain = tapPoint(of: app.tabBars.buttons["Übersicht"])
        measure("Übersicht erneut") { overviewAgain.tap() }
        // Nur die Rückkehr: Arbeit beim Verlassen (iOS fotografiert die Oberfläche hell und dunkel) sieht niemand,
        // iOS zählt sie nicht als Hänger.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended)
        Thread.sleep(forTimeInterval: 3)
        measure("Rückkehr in den Vordergrund") { app.activate() }
        XCTAssertTrue(app.element(labelContaining: "802 Aktivitäten").waitForExistence(timeout: 30), "Zwei Tipps haben nicht gebucht")
        let tooSlow = results.filter { $0.1 >= limit }
        XCTAssertTrue(tooSlow.isEmpty, "Hauptthread zu lange blockiert: \(tooSlow)")
    }

    /// Die Liste lädt nach: auch eine Fahrt weit hinter der ersten Ladung ist durch Scrollen erreichbar.
    @MainActor
    func testInboxReachesOlderEntriesByScrolling() throws {
        let tag = screenshotTag()
        let app = launch("large")
        app.first(id: "inboxLink").tapWhenReady(timeout: 60)
        XCTAssertTrue(app.buttons["inboxDismiss"].firstMatch.waitForExistence(timeout: 20))
        shot(app, "\(tag)-posteingang-oben")
        // 31. offene Fahrt von oben: 31 Tage vor dem 1.11.2026, also hinter der ersten Ladung.
        let older = app.element(labelContaining: "30. Sep")
        for _ in 0..<40 where !older.exists { app.swipeUp(velocity: .fast) }
        XCTAssertTrue(older.exists, "Ältere offene Aktivität ist nicht erreichbar")
        shot(app, "\(tag)-posteingang-aeltere-nachgeladen")
    }

    private func post(_ name: String) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("de.linolaske.eingelaufen.uitest.hang.\(name)" as CFString), nil, nil, true)
    }
}
