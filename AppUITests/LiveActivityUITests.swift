import XCTest

/// M7 (PLAN, SPEC 7.3, 14.2 „Live Activity: Vordergrundstart, Ablauf, Fehlerfallback und Auflösung“): echte Live Activity
/// im Simulator (`-UITestLiveActivities`), Fixture „inboxOne“: genau eine offene Fahrt (Tag 8) mit Vorschlag
/// „Canyon Endurace“, Alternative „Cube Agree“. Die Mitteilungszentrale zeigt Live Activities wie der Sperrbildschirm,
/// aber entsperrt, daher funktionieren die Tasten dort.
final class LiveActivityUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor private var springboard: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.springboard") }

    @MainActor
    private func launchWithLiveActivity(_ fixture: String = "inboxOne") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", fixture, "-UITestLiveActivities",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        // Nach einer Neuinstallation startet das System die App manchmal selbst im Hintergrund, ohne Testschalter und
        // damit mit dem echten Dateispeicher; XCTest holt dann diese Instanz nach vorn. Dann neu starten.
        if !app.staticTexts["Canyon Endurace"].waitForExistence(timeout: 10) {
            app.terminate()
            app.launch()
        }
        return app
    }

    /// Taste der Live Activity (Beschriftung „Übernehmen: …“ bzw. „Wählen: …“).
    @MainActor
    private func liveActivityButton(_ label: String) -> XCUIElement {
        springboard.buttons.matching(NSPredicate(format: "label CONTAINS %@", label)).firstMatch
    }

    /// iOS asks below the Live Activity, whether the app may (still) show them; the picture should show the activity alone.
    @MainActor
    private func allowLiveActivities() -> Bool {
        // The system's language, not the app's: German on the Mac here, English on GitHub's.
        let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Erlauben", "Immer erlauben", "Allow", "Always Allow"])).firstMatch
        guard allow.waitForExistence(timeout: 4) else { return false }
        allow.tap()
        XCTAssertTrue(waitForDisappearance(of: allow, timeout: 10))
        Thread.sleep(forTimeInterval: 1) // the card settles; a tap during the animation is lost
        return true
    }

    /// Mitteilungszentrale von oben herunterziehen.
    @MainActor
    private func openCoverSheet() {
        let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.005))
        top.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.75)))
    }

    @MainActor
    private func closeCoverSheet() {
        let bottom = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.995))
        bottom.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
    }

    /// iOS legt eine Live Activity in der Mitteilungszentrale manchmal in den Verlauf unter der Uhr (leerer Bildschirm,
    /// obwohl sie läuft): dann erst Wischen nach oben zeigt sie. Auch „ist weg“ gilt deshalb erst nach dem Wischen.
    @MainActor
    private func isInCoverSheet(_ element: XCUIElement, swipes: Int = 3) -> Bool {
        for _ in 0..<swipes {
            if element.waitForExistence(timeout: 6) { return true }
            let from = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            from.press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
        }
        return element.waitForExistence(timeout: 6)
    }

    /// Ganzer Bildschirm (auch außerhalb der App), angehängt und, mit SCREENSHOT_DIR, als Datei.
    @MainActor
    private func shotScreen(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    /// Ende zu Ende: Start im Vordergrund, Live Activity mit zwei Tasten in der Mitteilungszentrale, „Übernehmen“ bucht
    /// im Hintergrund (LiveActivityIntent im App-Prozess) und beendet sie; in der App ist nichts mehr offen.
    @MainActor
    func testLiveActivityAppearsAndConfirmBooksAndEndsIt() {
        let tag = screenshotTag()
        let app = launchWithLiveActivity()
        XCTAssertTrue(app.reveal(app.buttons["inboxLink"]), "vorher: eine offene Zuordnung")
        shotScreen("\(tag)-m7-1-vorher-app")

        XCUIDevice.shared.press(.home)
        openCoverSheet()
        let confirm = liveActivityButton("Übernehmen: Canyon Endurace")
        XCTAssertTrue(isInCoverSheet(confirm), "Live Activity mit Vorschlag erscheint")
        let asked = allowLiveActivities()
        XCTAssertTrue(liveActivityButton("Wählen: Cube Agree").exists, "zweite Taste: Alternative")
        shotScreen("\(tag)-m7-2-waehrend-live-activity")

        confirm.tap()
        // Right after the system question iOS sometimes drops the first tap (seen twice on GitHub's Macs).
        if asked, !waitForDisappearance(of: confirm, timeout: 8), confirm.exists { confirm.tap() }
        XCTAssertTrue(waitForDisappearance(of: confirm, timeout: 20), "Live Activity verschwindet nach der Auflösung")
        XCTAssertFalse(isInCoverSheet(confirm, swipes: 1), "auch nicht im Verlauf der Mitteilungszentrale")
        shotScreen("\(tag)-m7-3-nachher-mitteilungszentrale")
        closeCoverSheet()

        app.activate()
        XCTAssertTrue(app.tabBars.buttons["Verlauf"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["inboxLink"].waitForExistence(timeout: 4), "nichts mehr offen")
        app.tabBars.buttons["Verlauf"].tap()
        let rides = app.buttons.matching(identifier: "activityRow.Canyon Endurace")
        XCTAssertTrue(rides.firstMatch.waitForExistence(timeout: 8))
        // At the largest text size the list builds only one row at a time; that run is for the pictures.
        if tag != "xxl" { XCTAssertTrue(rides.element(boundBy: 1).waitForExistence(timeout: 8), "beide Fahrten tragen den Canyon") }
        shotScreen("\(tag)-m7-4-nachher-app")
    }

    /// Abbruch: Tippen auf die Live Activity öffnet den Posteingang (Deep Link), dort „Nicht zuordnen“; die Live Activity
    /// verschwindet trotzdem, nichts wird gebucht.
    @MainActor
    func testTappingOpensTheInboxAndDismissingThereEndsIt() {
        let tag = screenshotTag()
        let app = launchWithLiveActivity()
        XCTAssertTrue(app.reveal(app.buttons["inboxLink"]))
        XCUIDevice.shared.press(.home)
        openCoverSheet()
        let confirm = liveActivityButton("Übernehmen: Canyon Endurace")
        XCTAssertTrue(isInCoverSheet(confirm), "Live Activity erscheint")
        shotScreen("\(tag)-m7-5-abbruch-1-live-activity")
        // Auf den Kopf der Aktivität tippen, nicht auf eine Taste.
        let header = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Womit warst du unterwegs?")).firstMatch
        XCTAssertTrue(header.exists)
        header.tap()
        XCTAssertTrue(app.navigationBars["Zuordnung"].waitForExistence(timeout: 15), "Posteingang ist offen")
        app.buttons["inboxDismiss"].firstMatch.tapWhenReady()
        XCTAssertTrue(app.element(id: "inboxEmpty").waitForExistence(timeout: 8))
        shotScreen("\(tag)-m7-5-abbruch-2-app")

        XCUIDevice.shared.press(.home)
        openCoverSheet()
        XCTAssertFalse(isInCoverSheet(liveActivityButton("Übernehmen: Canyon Endurace"), swipes: 1),
                       "Live Activity ist nach dem Abbruch weg")
        shotScreen("\(tag)-m7-5-abbruch-3-mitteilungszentrale")
        closeCoverSheet()
    }

    /// Fallback (SPEC 7.3: zwingend): ohne Live Activities (wie vom Nutzer abgeschaltet) erscheint nichts, der Posteingang
    /// erledigt die Zuordnung.
    @MainActor
    func testWithoutLiveActivitiesTheInboxStillResolves() {
        let app = launch("inboxOne")
        XCTAssertTrue(app.reveal(app.buttons["inboxLink"]))
        XCUIDevice.shared.press(.home)
        openCoverSheet()
        XCTAssertFalse(isInCoverSheet(liveActivityButton("Canyon Endurace"), swipes: 1), "keine Live Activity")
        closeCoverSheet()
        app.activate()
        app.tapRevealed(app.buttons["inboxLink"])
        app.buttons["inboxConfirm"].firstMatch.tapWhenReady()
        XCTAssertTrue(app.element(id: "inboxEmpty").waitForExistence(timeout: 8), "Posteingang funktioniert ohne Live Activity")
    }

    @MainActor
    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval) -> Bool {
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }
}
