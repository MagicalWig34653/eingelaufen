import XCTest

/// Erzeugt Screenshots der Kernscreens in hell, dunkel und XXL (PLAN M2). Prüft nebenbei, dass nichts abgeschnitten
/// unerreichbar ist: Primäraktionen bleiben bei XXL erreichbar. Dateien nur mit TEST_RUNNER_SCREENSHOT_DIR.
final class ScreenshotUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testCoreScreens() {
        do {
            // Darstellung stellt der Aufrufer systemweit per `simctl ui` ein (hell, dunkel, XXL); der Name kommt aus SCREENSHOT_TAG.
            let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"

            var app = launch("fresh")
            XCTAssertTrue(app.buttons["onboardingNext"].waitForExistence(timeout: 8))
            shot(app, "\(tag)-1-onboarding-sportarten")
            app.buttons["onboardingNext"].tap()
            shot(app, "\(tag)-2-onboarding-health")
            XCTAssertTrue(app.buttons["onboardingHealthLater"].isHittable)
            app.terminate()

            app = launch("empty")
            XCTAssertTrue(app.buttons["addFirstGear"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["addFirstGear"].isHittable)
            shot(app, "\(tag)-3-uebersicht-leer")
            app.terminate()

            app = launch("basic")
            XCTAssertTrue(app.tabBars.buttons["Ausrüstung"].waitForExistence(timeout: 8))
            shot(app, "\(tag)-4-uebersicht")
            app.tabBars.buttons["Ausrüstung"].tap()
            XCTAssertTrue(app.buttons["gear.Canyon Endurace"].waitForExistence(timeout: 8))
            shot(app, "\(tag)-5-ausruestung")
            app.buttons["gear.Canyon Endurace"].tap()
            XCTAssertTrue(app.buttons["detailName"].exists || app.staticTexts["detailName"].waitForExistence(timeout: 8))
            shot(app, "\(tag)-6-detail")
            XCTAssertTrue(app.reveal(app.buttons["detailAddActivity"]))
            app.buttons["detailAddActivity"].tap()
            XCTAssertTrue(app.buttons["activitySave"].waitForExistence(timeout: 8))
            shot(app, "\(tag)-7-aktivitaet-eintragen")
            app.buttons["activityCancel"].tap()
            app.navigationBars.buttons.firstMatch.tap()
            app.tabBars.buttons["Verlauf"].tap()
            XCTAssertTrue(app.buttons["historyAddButton"].waitForExistence(timeout: 8))
            shot(app, "\(tag)-8-verlauf")
            app.buttons["historyAddButton"].tap()
            XCTAssertTrue(app.buttons["activityCancel"].waitForExistence(timeout: 8))
            app.buttons["activityCancel"].tap()
            app.tabBars.buttons["Ausrüstung"].tap()
            app.buttons["gearAddButton"].tapWhenReady()
            XCTAssertTrue(app.buttons["category.cycling"].waitForExistence(timeout: 8))
            shot(app, "\(tag)-9-vorlage-kategorie")
            app.buttons["category.cycling"].tap()
            shot(app, "\(tag)-10-vorlage-liste")
            app.terminate()
        }
    }

    /// M3: Onboarding-Schritt 2, importierter Verlauf, Import-Status (abgeglichen, nichts sichtbar, ausstehend).
    @MainActor
    func testHealthScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        var app = launch("fresh", health: "workouts")
        app.buttons["onboardingNext"].tapWhenReady()
        XCTAssertTrue(app.buttons["onboardingHealthConnect"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m3-1-onboarding-health")
        app.buttons["onboardingHealthConnect"].tap()
        app.buttons["onboardingFirstGearLater"].tapWhenReady()
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        XCTAssertTrue(app.element(labelContaining: "42,3 km").waitForExistence(timeout: 10))
        shot(app, "\(tag)-m3-2-verlauf-importiert")
        app.buttons["settingsButton"].tap()
        XCTAssertTrue(app.element(labelContaining: "Abgeglichen").waitForExistence(timeout: 10))
        shot(app, "\(tag)-m3-3-einstellungen-abgeglichen")
        app.terminate()

        for (scenario, status, name) in [("empty", "Keine Trainings sichtbar", "4-einstellungen-nichts-sichtbar"),
                                         ("locked", "Import ausstehend", "5-einstellungen-ausstehend")] {
            app = launch("empty", health: scenario)
            app.buttons["settingsButton"].tapWhenReady()
            if scenario == "empty" { shot(app, "\(tag)-m3-6-einstellungen-nicht-verbunden") }
            app.tapRevealed(app.buttons["healthConnect"])
            XCTAssertTrue(app.element(labelContaining: status).waitForExistence(timeout: 10))
            shot(app, "\(tag)-m3-\(name)")
            app.terminate()
        }
    }

    /// M5: Komponenten, Wartung, Regel-/Messwert-Status, Hinweise (hell/dunkel stellt der Aufrufer ein).
    @MainActor
    func testNestedScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        let app = launch("nested")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        XCTAssertTrue(app.buttons["component.Laufrad"].waitForExistence(timeout: 8))
        app.tapRevealed(app.buttons["component.Laufrad"])
        app.tapRevealed(app.buttons["component.Reifen"])
        XCTAssertTrue(app.element(id: "installedIn").waitForExistence(timeout: 8))
        XCTAssertTrue(app.element(id: "installedIn").label.contains("Canyon Endurace › Laufrad"))
        shot(app, "\(tag)-m5-6-verschachtelt-pfad")
    }

    @MainActor
    func testMaintenanceScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        let app = launch("maintenance")
        XCTAssertTrue(app.element(id: "hint.Kette").waitForExistence(timeout: 10))
        shot(app, "\(tag)-m5-1-uebersicht-hinweis")
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        XCTAssertTrue(app.buttons["component.Kette"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m5-2-detail-komponenten-wartung")
        app.tapRevealed(app.buttons["component.Kette"])
        XCTAssertTrue(app.staticTexts["detailName"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m5-3-komponente-kopf")
        app.swipeUp()
        shot(app, "\(tag)-m5-4-komponente-wartung-status")
        app.swipeDown(); app.swipeDown()
        app.buttons["componentReplace.Kette"].tapWhenReady()
        XCTAssertTrue(app.textFields["replaceName"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m5-5-ersetzen")
    }

    /// M4: Übersicht mit offener Zuordnung, Posteingang, Auswahl-Dialog, Verlauf, Regeln und Sets (hell/dunkel stellt der Aufrufer ein).
    @MainActor
    func testInboxScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        let app = launch("inbox")
        let link = app.buttons["inboxLink"]
        XCTAssertTrue(app.reveal(link))
        shot(app, "\(tag)-m4-1-uebersicht-offen")
        link.tap()
        XCTAssertTrue(app.buttons["inboxConfirm"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m4-2-posteingang")
        app.buttons["inboxChange"].firstMatch.tap()
        XCTAssertTrue(app.buttons["presetOffer.Rennrad komplett"].waitForExistence(timeout: 8))
        app.buttons["presetOffer.Rennrad komplett"].tap()
        shot(app, "\(tag)-m4-3-auswahl-set")
        app.buttons["assignCancel"].tap()
        app.switches["inboxRemember"].firstMatch.flip()
        app.buttons["inboxConfirm"].firstMatch.tap()
        XCTAssertTrue(app.buttons["inboxChange"].firstMatch.waitForExistence(timeout: 8))
        shot(app, "\(tag)-m4-4-posteingang-eine-offen")
        app.navigationBars.buttons.firstMatch.tap()
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        XCTAssertTrue(app.element(id: "historyList").waitForExistence(timeout: 8))
        shot(app, "\(tag)-m4-5-verlauf")
        app.buttons["settingsButton"].tapWhenReady()
        app.buttons["rulesLink"].tapWhenReady()
        XCTAssertTrue(app.switches["ruleToggle"].firstMatch.waitForExistence(timeout: 8))
        shot(app, "\(tag)-m4-6-regeln")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["presetsLink"].tapWhenReady()
        XCTAssertTrue(app.element(labelContaining: "Rennrad komplett").waitForExistence(timeout: 8))
        shot(app, "\(tag)-m4-7-sets")
    }

    /// M6: Einstellungen › Mitteilungen mit Ruhezeit und die aufgeklappte Mitteilung mit ihren Aktionen (hell/dunkel stellt der Aufrufer ein).
    @MainActor
    func testNotificationScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        var app = launch("inboxOne")
        app.buttons["settingsButton"].tapWhenReady()
        let toggle = app.switches["quietHoursToggle"]
        XCTAssertTrue(app.reveal(toggle))
        toggle.flip()
        XCTAssertTrue(app.reveal(app.first(id: "notificationStatus")))
        shot(app, "\(tag)-m6-1-einstellungen-mitteilungen")
        app.terminate()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Erlauben", "Allow"])).firstMatch
        var found: XCUIElement?
        // The banner is pictured over the app, in both looks: expanded over the Home Screen the simulator adds a stray
        // keyboard. A fresh simulator asks for permission late, so a further launch schedules the notification anew.
        for _ in 1...3 where found == nil {
            app = XCUIApplication()
            app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", "inboxOne", "-UITestNotifications",
                                   "-UITestNotificationDelay", "30", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
            app.launch()
            XCTAssertTrue(app.reveal(app.buttons["inboxLink"]))
            if allow.waitForExistence(timeout: 10) { allow.tap() }
            found = waitForBanner(containing: "Ausrüstung bestätigen", on: springboard)
        }
        guard let banner = found else {
            shot(springboard, "\(tag)-m6-2-missing")
            return XCTFail("keine Mitteilung")
        }
        banner.press(forDuration: 1.5)
        XCTAssertTrue(springboard.buttons["Vorschlag übernehmen"].waitForExistence(timeout: 8))
        shot(springboard, "\(tag)-m6-2-mitteilung-aktionen")
        springboard.buttons["Später"].tap()
    }

    /// M8: Einstellungen › Daten, Export-Hinweis, Alles löschen, Löschen im Detail und in der Aktivität, Import-Vorschau mit
    /// abweichendem Eintrag (hell/dunkel stellt der Aufrufer ein).
    @MainActor
    func testDataScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        let app = launch("basic")
        // Bestätigungsdialoge sind hier Popover ohne „Abbrechen“: ein Tipp daneben schließt sie.
        func closeDialog() {
            let outside = app.element(id: "PopoverDismissRegion")
            if outside.exists { outside.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5)).tap() }
            XCTAssertTrue(app.sheets.firstMatch.waitForNonExistence(timeout: 5), "Dialog schließt nicht")
        }
        app.buttons["settingsButton"].tapWhenReady()
        XCTAssertTrue(app.reveal(app.buttons["deleteAllData"]))
        shot(app, "\(tag)-m8-1-einstellungen-daten")
        app.buttons["deleteAllData"].tap()
        XCTAssertTrue(app.sheets.firstMatch.buttons["confirmDeleteAll"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "\(tag)-m8-2-alles-loeschen")
        closeDialog()
        app.tapRevealed(app.buttons["exportBackup"])
        XCTAssertTrue(app.element(labelContaining: "nicht verschlüsselt").waitForExistence(timeout: 5))
        shot(app, "\(tag)-m8-3-export-hinweis")
        app.sheets.firstMatch.buttons["exportConfirm"].firstMatch.tapWhenReady()
        saveInFilesPicker(app)
        app.buttons["settingsDone"].tapWhenReady()

        // Nach dem Export lokal umbenennen: die Vorschau zeigt dann einen abweichenden Eintrag.
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Tennisschläger"].tapWhenReady()
        app.tapRevealed(app.buttons["detailRename"])
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText(" alt")
        app.alerts.buttons["Speichern"].tap()
        app.tapRevealed(app.buttons["detailDelete"])
        XCTAssertTrue(app.sheets.firstMatch.buttons["confirmDeleteGear"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "\(tag)-m8-4-ausruestung-loeschen")
        closeDialog()

        app.tabBars.buttons["Verlauf"].tapWhenReady()
        app.buttons["activityRow.Laufschuhe Pegasus"].tapWhenReady()
        app.tapRevealed(app.buttons["activityDelete"])
        XCTAssertTrue(app.sheets.firstMatch.buttons["confirmDeleteActivity"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "\(tag)-m8-5-aktivitaet-loeschen")
        closeDialog()
        app.navigationBars.buttons.firstMatch.tap()

        app.buttons["settingsButton"].tapWhenReady()
        app.tapRevealed(app.buttons["importBackup"])
        openFromFilesPicker(app)
        XCTAssertTrue(app.element(id: "previewCount.gear").waitForExistence(timeout: 15))
        XCTAssertTrue(app.element(id: "previewCount.gear").label.contains("abweichend"), app.element(id: "previewCount.gear").label)
        shot(app, "\(tag)-m8-6-vorschau")
        // Karte F33E735D: „Bestand ersetzen“ ist vorgewählt; Importieren fragt vorher nach.
        app.buttons["restoreConfirm"].tap()
        XCTAssertTrue(app.sheets.firstMatch.buttons["restoreReplaceConfirm"].firstMatch.waitForExistence(timeout: 5))
        shot(app, "\(tag)-m8-8-ersetzen-rueckfrage")
        closeDialog()
        app.swipeUp()
        app.buttons["Zusammenführen, Bestand gewinnt"].firstMatch.tap()
        shot(app, "\(tag)-m8-7-vorschau-modus")
    }

    /// M9.1: Verlauf gesamt, Filter, gefiltert und leerer Filter (hell/dunkel/XXL stellt der Aufrufer ein).
    @MainActor
    func testHistoryScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        let app = launch("history")
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        XCTAssertTrue(app.element(id: "historyList").waitForExistence(timeout: 10))
        shot(app, "\(tag)-m9-1-verlauf")
        app.swipeUp()
        shot(app, "\(tag)-m9-2-verlauf-weiter")
        app.buttons["historyFilter"].tapWhenReady()
        XCTAssertTrue(app.buttons["filterGear"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m9-3-filter")
        app.buttons["filterGear"].tap()
        app.buttons["Kette"].tapWhenReady()
        app.buttons["filterDone"].tapWhenReady()
        XCTAssertTrue(app.buttons["filterDone"].waitForNonExistence(timeout: 5))
        app.swipeDown()
        XCTAssertTrue(app.element(id: "historyCounts").waitForExistence(timeout: 8))
        shot(app, "\(tag)-m9-4-gefiltert-kette")
        // Der Einbau der Kette ist der älteste Eintrag und steht unten.
        app.swipeUp()
        shot(app, "\(tag)-m9-4b-kette-einbau")
        app.buttons["historyFilter"].tapWhenReady()
        app.buttons["filterPeriod"].tapWhenReady()
        app.buttons["Letzte 7 Tage"].tapWhenReady()
        app.buttons["filterDone"].tapWhenReady()
        XCTAssertTrue(app.buttons["historyEmptyReset"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m9-5-keine-treffer")
        app.buttons["historyEmptyReset"].tap()
        XCTAssertTrue(app.element(id: "historyList").waitForExistence(timeout: 8))
        shot(app, "\(tag)-m9-6-zurueckgesetzt")
    }

    /// M9.2: Übersicht mit Einstieg, Kostenansicht (Teile beim Rad, Distanz unvollständig), Filter, Leerzustand, Detail,
    /// Kaufpreis und Fehlermeldung (hell/dunkel/XXL stellt der Aufrufer ein).
    @MainActor
    func testCostScreens() {
        let tag = ProcessInfo.processInfo.environment["SCREENSHOT_TAG"] ?? "light"
        let app = launch("costs")
        XCTAssertTrue(app.reveal(app.buttons["costsLink"]))
        shot(app, "\(tag)-m92-0-uebersicht")
        app.buttons["costsLink"].tap()
        XCTAssertTrue(app.element(id: "costsList").waitForExistence(timeout: 10))
        shot(app, "\(tag)-m92-1-kosten")
        app.swipeUp()
        shot(app, "\(tag)-m92-2-kosten-weiter")
        app.swipeDown()
        app.buttons["costSport"].tapWhenReady()
        app.buttons["Laufen"].tapWhenReady()
        XCTAssertTrue(app.buttons["costRow.Laufschuhe Pegasus"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m92-5-filter-laufen")
        app.buttons["costSport"].tapWhenReady()
        app.buttons["Alle Sportarten"].tapWhenReady()
        app.buttons["costPeriod"].tapWhenReady()
        app.buttons["Letzte 7 Tage"].tapWhenReady()
        XCTAssertTrue(app.buttons["costFilterReset"].waitForExistence(timeout: 8))
        shot(app, "\(tag)-m92-6-leer-im-zeitraum")
        app.navigationBars.buttons.firstMatch.tap()
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.buttons["gear.Canyon Endurace"].tapWhenReady()
        XCTAssertTrue(app.reveal(app.element(id: "detailCostTotal")), "Kosten im Detail")
        shot(app, "\(tag)-m92-3-detail-kosten")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["gear.Helm"].tapWhenReady()
        app.tapRevealed(app.buttons["detailPurchasePrice"])
        let alert = app.alerts["Kaufpreis"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        shot(app, "\(tag)-m92-4-kaufpreis")
        alert.textFields.firstMatch.tap()
        alert.textFields.firstMatch.typeText("1,2,3")
        alert.buttons["Speichern"].tap()
        XCTAssertTrue(app.alerts["Hinweis"].waitForExistence(timeout: 5))
        shot(app, "\(tag)-m92-7-fehlermeldung")
    }
}

/// M9.3: the screens with 10,000 activities, and what they show while reading or after a failed read.
final class LargeStockScreenshotUITests: XCTestCase {

    @MainActor
    func testLargeStockScreens() {
        let tag = screenshotTag()
        let app = launch("huge")
        XCTAssertTrue(app.first(id: "inboxLink").waitForExistence(timeout: 180))
        shot(app, "\(tag)-gross-uebersicht")
        app.first(id: "inboxLink").tap()
        XCTAssertTrue(app.buttons["inboxDismiss"].firstMatch.waitForExistence(timeout: 60))
        shot(app, "\(tag)-gross-posteingang")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.first(id: "costsLink").tapWhenReady(timeout: 30)
        XCTAssertTrue(app.element(labelContaining: "Canyon Endurace").waitForExistence(timeout: 60))
        shot(app, "\(tag)-gross-kosten")
        app.tabBars.buttons["Verlauf"].tap()
        XCTAssertTrue(app.first(id: "historyList").waitForExistence(timeout: 60))
        shot(app, "\(tag)-gross-verlauf")
        app.tabBars.buttons["Ausrüstung"].tap()
        XCTAssertTrue(app.first(id: "gear.Cube Agree").waitForExistence(timeout: 30))
        shot(app, "\(tag)-gross-ausruestung")
        app.buttons["settingsButton"].tap()
        XCTAssertTrue(app.navigationBars["Einstellungen"].waitForExistence(timeout: 30))
        shot(app, "\(tag)-gross-einstellungen")
        app.buttons["settingsDone"].tapWhenReady()
        app.first(id: "gear.Cube Agree").tapWhenReady(timeout: 30)
        XCTAssertTrue(app.first(id: "detailName").waitForExistence(timeout: 30))
        shot(app, "\(tag)-gross-gegenstand")
        // The history of the bike sits below; scrolling to it loads it page by page.
        for _ in 0..<8 { app.swipeUp(velocity: .fast) }
        shot(app, "\(tag)-gross-gegenstand-verlauf")
    }

    /// Gear detail and inbox: placeholder and read error appear and disappear again. Pictures before, during and after.
    @MainActor
    func testDetailLoadingAndError() {
        let tag = screenshotTag()
        for (kind, argument) in [("laden", "-UITestHoldDetailReads"), ("fehler", "-UITestFailDetailReads")] {
            let app = launchStates("inbox", argument)
            XCTAssertTrue(app.first(id: "inboxLink").waitForExistence(timeout: 30))
            shot(app, "\(tag)-posteingang-\(kind)-1-vorher")
            app.first(id: "inboxLink").tap()
            passState(app, kind, "\(tag)-posteingang-\(kind)")
            app.terminate()

            // A second launch: a released hold stays released.
            let gear = launchStates("inbox", argument)
            gear.tabBars.buttons["Ausrüstung"].tapWhenReady(timeout: 30)
            let row = gear.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'gear.'")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 20))
            shot(gear, "\(tag)-gegenstand-\(kind)-1-vorher")
            row.tap()
            passState(gear, kind, "\(tag)-gegenstand-\(kind)")
            gear.terminate()
        }
    }

    /// The note above values that could not be reloaded: it stays while a retry fails and goes away after a good one,
    /// with the new values.
    @MainActor
    func testStaleNoteDisappearsAfterRetry() {
        let tag = screenshotTag()
        let app = launchStates("inbox", "-UITestFailStockReloads")
        app.first(id: "inboxLink").tapWhenReady(timeout: 30)
        let dismiss = app.buttons.matching(identifier: "inboxDismiss").firstMatch
        // The ride on top, which gets dismissed.
        let dismissed = app.element(labelContaining: "35 km")
        XCTAssertTrue(dismiss.waitForExistence(timeout: 20))
        XCTAssertTrue(dismissed.exists)
        shot(app, "\(tag)-posteingang-veraltet-1-vorher")
        dismiss.tap()
        let retry = app.buttons["stockRetry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 20), "Lesefehler ohne Meldung")
        shot(app, "\(tag)-posteingang-veraltet-2-waehrend")
        retry.tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 20), "Hinweis fehlt nach erneutem Fehler")
        retry.tap()
        assertNoStaleNote(app)
        XCTAssertTrue(dismissed.waitForNonExistence(timeout: 20), "Werte nicht neu geladen")
        shot(app, "\(tag)-posteingang-veraltet-3-nachher")
    }

    /// Leaving the screen without retrying drops the note: coming back reads afresh.
    @MainActor
    func testStaleNoteDisappearsWhenTheScreenIsLeft() {
        let app = launchStates("inbox", "-UITestFailStockReloads")
        app.first(id: "inboxLink").tapWhenReady(timeout: 30)
        app.buttons.matching(identifier: "inboxDismiss").firstMatch.tapWhenReady(timeout: 20)
        XCTAssertTrue(app.buttons["stockRetry"].waitForExistence(timeout: 20), "Lesefehler ohne Meldung")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.first(id: "inboxLink").tapWhenReady(timeout: 30)
        XCTAssertTrue(app.buttons["inboxDismiss"].firstMatch.waitForExistence(timeout: 20))
        assertNoStaleNote(app)
    }

    /// Nothing new: the history is read again on coming back to it, with unchanged data.
    @MainActor
    func testStaleNoteDisappearsWhenNothingChanged() {
        let tag = screenshotTag()
        let app = launchStates("history", "-UITestFailStockReloads")
        app.tabBars.buttons["Verlauf"].tapWhenReady(timeout: 30)
        let counts = app.element(id: "historyCounts")
        XCTAssertTrue(counts.waitForExistence(timeout: 30))
        let before = counts.label
        shot(app, "\(tag)-verlauf-veraltet-1-vorher")
        app.tabBars.buttons["Übersicht"].tap()
        app.tabBars.buttons["Verlauf"].tap()
        let retry = app.buttons["stockRetry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 20), "Lesefehler ohne Meldung")
        shot(app, "\(tag)-verlauf-veraltet-2-waehrend")
        retry.tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 20), "Hinweis fehlt nach erneutem Fehler")
        retry.tap()
        assertNoStaleNote(app)
        XCTAssertEqual(counts.label, before)
        shot(app, "\(tag)-verlauf-veraltet-3-nachher")
    }

    @MainActor
    private func assertNoStaleNote(_ app: XCUIApplication) {
        XCTAssertTrue(app.element(labelContaining: "nicht aktuell").waitForNonExistence(timeout: 20), "Hinweis bleibt stehen")
        XCTAssertFalse(app.buttons["stockRetry"].exists)
    }

    /// Overview and history: placeholder and read error appear and disappear again.
    @MainActor
    func testStockLoadingAndError() {
        let tag = screenshotTag()
        for (kind, argument) in [("laden", "-UITestHoldStockReads"), ("fehler", "-UITestFailStockReads")] {
            // The overview is the first screen: before it there is only the home screen of the iPhone.
            XCUIDevice.shared.press(.home)
            let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            XCTAssertTrue(home.wait(for: .runningForeground, timeout: 10))
            shot(home, "\(tag)-uebersicht-\(kind)-1-vorher")
            let app = launchStates("history", argument)
            passState(app, kind, "\(tag)-uebersicht-\(kind)")
            app.terminate()

            let history = launchStates("history", argument)
            history.tabBars.buttons["Ausrüstung"].tapWhenReady(timeout: 30)
            shot(history, "\(tag)-verlauf-\(kind)-1-vorher")
            history.tabBars.buttons["Verlauf"].tap()
            passState(history, kind, "\(tag)-verlauf-\(kind)")
            history.terminate()
        }
    }

    @MainActor
    private func launchStates(_ fixture: String, _ argument: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", fixture, argument,
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        return app
    }

    /// Takes the picture of the state ("laden" or "fehler"), ends it and takes the picture after it.
    @MainActor
    private func passState(_ app: XCUIApplication, _ kind: String, _ name: String) {
        let placeholder = app.element(labelContaining: "Wird geladen"), retry = app.buttons["stockRetry"]
        XCTAssertTrue((kind == "laden" ? placeholder : retry).waitForExistence(timeout: 30), "Zustand fehlt: \(name)")
        shot(app, "\(name)-2-waehrend")
        if kind == "laden" { releaseStockReads() } else { retry.tap() }
        XCTAssertTrue(placeholder.waitForNonExistence(timeout: 20), "Platzhalter bleibt stehen: \(name)")
        XCTAssertTrue(retry.waitForNonExistence(timeout: 20), "Fehlermeldung bleibt stehen: \(name)")
        shot(app, "\(name)-3-nachher")
    }
}
