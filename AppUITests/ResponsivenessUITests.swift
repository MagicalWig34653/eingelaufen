import XCTest

/// Karte 91BB6798 („Hängt manchmal“): Bestand mit 1503 Aktivitäten, davon 804 offen (erfunden, Fixture „large“).
/// Gemessen wird je Schritt die längste Zeit, in der der Hauptthread der App nicht reagiert (`HangMonitor`, nur Debug).
final class ResponsivenessUITests: XCTestCase {

    /// Ab 250 ms meldet iOS einen Hänger.
    private let limit = 250
    /// The first save after loading the whole stock: SwiftData then works through that history once on the main thread.
    private let firstSaveLimit = 1_000
    /// GitHub's virtual Mac is two to five times slower (`app.yml` sets the factor); on a real Mac it is 1.
    private let factor = ProcessInfo.processInfo.environment["PERFORMANCE_LIMIT_FACTOR"].flatMap(Int.init) ?? 1

    @MainActor
    func testNoHangWithLargeStock() throws {
        try walk(fixture: "large", open: 804)
    }

    /// M9.3: 10,000 activities and 1,000 maintenance events (docs/PLAN.md).
    @MainActor
    func testNoHangWithHugeStock() throws {
        try walk(fixture: "huge", open: 1_000)
    }

    @MainActor
    private func walk(fixture: String, open: Int) throws {
        let tag = screenshotTag()
        let app = XCUIApplication()
        app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", fixture, "-UITestHangMonitor",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        let inbox = app.first(id: "inboxLink")
        XCTAssertTrue(inbox.waitForExistence(timeout: 180), "Übersicht mit offenen Zuordnungen fehlt")
        XCTAssertTrue(app.element(labelContaining: "\(grouped(open)) Aktivitäten").exists
                      || app.element(labelContaining: "\(open) Aktivitäten").exists)
        shot(app, "\(tag)-\(fixture)-uebersicht")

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
        // A button under the floating tab bar exists but a tap on it switches tabs, so bring it into view first.
        let confirmButton = app.buttons.matching(identifier: "inboxConfirm").firstMatch
        XCTAssertTrue(app.reveal(confirmButton), "Vorschlag nicht im Bild")
        let confirm = tapPoint(of: confirmButton)
        measure("Erstes Speichern nach dem Laden") { confirm.tap() }
        let dismissButton = app.buttons.matching(identifier: "inboxDismiss").firstMatch
        XCTAssertTrue(app.reveal(dismissButton), "Nicht zuordnen nicht im Bild")
        let dismiss = tapPoint(of: dismissButton)
        measure("Nicht zuordnen") { dismiss.tap() }
        let back = tapPoint(of: app.navigationBars.buttons.element(boundBy: 0))
        measure("zurück zur Übersicht") { back.tap() }
        let history = tapPoint(of: app.tabBars.buttons["Verlauf"])
        measure("Verlauf öffnen") { history.tap() }
        shot(app, "\(tag)-\(fixture)-verlauf")
        let costsTab = tapPoint(of: app.tabBars.buttons["Übersicht"])
        measure("Übersicht vor Kosten") { costsTab.tap() }
        // The overview is longer than one screen: a tap below the fold would hit nothing.
        let costsLink = app.first(id: "costsLink")
        XCTAssertTrue(app.reveal(costsLink), "Kosten nicht im Bild")
        let costs = tapPoint(of: costsLink)
        measure("Kosten öffnen") { costs.tap() }
        XCTAssertTrue(app.navigationBars["Kosten"].waitForExistence(timeout: 10), "Kosten nicht geöffnet")
        shot(app, "\(tag)-\(fixture)-kosten")
        let fromCosts = tapPoint(of: app.navigationBars.buttons.element(boundBy: 0))
        measure("zurück aus Kosten") { fromCosts.tap() }
        let overview = tapPoint(of: app.tabBars.buttons["Übersicht"])
        measure("Übersicht öffnen") { overview.tap() }
        let gearTab = tapPoint(of: app.tabBars.buttons["Ausrüstung"])
        measure("Ausrüstung öffnen") { gearTab.tap() }
        let bike = tapPoint(of: app.first(id: "gear.Cube Agree"))
        measure("Gegenstand öffnen") { bike.tap() }
        XCTAssertTrue(app.first(id: "detailName").waitForExistence(timeout: 10))
        shot(app, "\(tag)-\(fixture)-gegenstand")
        let overviewAgain = tapPoint(of: app.tabBars.buttons["Übersicht"])
        measure("Übersicht erneut") { overviewAgain.tap() }
        // Nur die Rückkehr: Arbeit beim Verlassen (iOS fotografiert die Oberfläche hell und dunkel) sieht niemand,
        // iOS zählt sie nicht als Hänger.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended)
        Thread.sleep(forTimeInterval: 3)
        measure("Rückkehr in den Vordergrund") { app.activate() }
        XCTAssertTrue(app.element(labelContaining: "\(grouped(open - 2)) Aktivitäten").waitForExistence(timeout: 30)
                      || app.element(labelContaining: "\(open - 2) Aktivitäten").exists, "Zwei Tipps haben nicht gebucht")
        let tooSlow = results.filter {
            $0.1 >= factor * ($0.0 == "Erstes Speichern nach dem Laden" ? firstSaveLimit : limit)
        }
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

    /// Fixture „paging“: 22 offene Fahrten, das Nachladen hält der Test an. Die Zeile „Noch 2 ältere Aktivitäten“
    /// steht am Ende der ersten Ladung; nach der Freigabe ist die älteste Fahrt da und die Zeile weg.
    @MainActor
    func testMoreRowShowsUntilOlderEntriesAreLoaded() {
        let tag = screenshotTag()
        let app = openPagingInbox()
        let more = app.element(id: "inboxMore"), oldest = app.element(labelContaining: "10. Okt")
        XCTAssertFalse(more.exists, "oben ist die Zeile noch nicht geladen")
        shot(app, "\(tag)-nachladen-1-vorher")
        scrollUp(app, until: more)
        XCTAssertEqual(more.label, "Noch 2 ältere Aktivitäten")
        XCTAssertFalse(oldest.exists, "noch nicht nachgeladen")
        // Vorhanden heißt noch nicht sichtbar: die Zeile muss im Bild über der Tab-Leiste stehen.
        app.swipeUp(velocity: .fast)
        XCTAssertTrue(app.reveal(more), "Zeile nicht im Bild")
        shot(app, "\(tag)-nachladen-2-waehrend")
        releaseInboxPaging()
        XCTAssertTrue(more.waitForNonExistence(timeout: 8), "Zeile bleibt nach dem Nachladen stehen")
        scrollUp(app, until: oldest)
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        XCTAssertTrue(oldest.exists, "älteste offene Aktivität fehlt")
        XCTAssertFalse(more.exists, "am Ende der Liste steht keine Zeile mehr")
        shot(app, "\(tag)-nachladen-3-nachher")
    }

    /// Bringt Zuordnen den Rest auf eine Seite (20), verschwindet die Zeile, ohne dass nachgeladen wird.
    @MainActor
    func testMoreRowDisappearsWhenAssigningLeavesOnePage() {
        let app = openPagingInbox()
        let more = app.element(id: "inboxMore")
        scrollUp(app, until: more)
        XCTAssertEqual(more.label, "Noch 2 ältere Aktivitäten")
        dismissLastCard(app)
        scrollUp(app, until: app.element(labelContaining: "Noch 1 ältere Aktivität"))
        dismissLastCard(app)
        XCTAssertTrue(more.waitForNonExistence(timeout: 8), "20 offen: keine Zeile mehr")
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        XCTAssertFalse(more.exists)
        XCTAssertTrue(app.element(labelContaining: "10. Okt").exists, "die älteste Fahrt steht jetzt in der ersten Seite")
    }

    @MainActor
    private func openPagingInbox() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", "paging", "-UITestHoldInboxPaging",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.first(id: "inboxLink").tapWhenReady(timeout: 30)
        XCTAssertTrue(app.buttons["inboxDismiss"].firstMatch.waitForExistence(timeout: 20))
        return app
    }

    @MainActor
    private func scrollUp(_ app: XCUIApplication, until element: XCUIElement) {
        for _ in 0..<40 where !element.exists { app.swipeUp(velocity: .fast) }
        XCTAssertTrue(element.waitForExistence(timeout: 5), "nicht erreicht: \(element)")
    }

    /// „Nicht zuordnen“ auf der untersten geladenen Karte (direkt über der Zeile).
    @MainActor
    private func dismissLastCard(_ app: XCUIApplication) {
        let buttons = app.buttons.matching(identifier: "inboxDismiss")
        let last = buttons.element(boundBy: buttons.count - 1)
        XCTAssertTrue(app.reveal(last))
        last.tap()
    }

    private func grouped(_ n: Int) -> String {
        n.formatted(.number.locale(Locale(identifier: "de_DE")))
    }

    private func post(_ name: String) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("de.linolaske.eingelaufen.uitest.hang.\(name)" as CFString), nil, nil, true)
    }
}
