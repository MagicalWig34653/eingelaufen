import XCTest

/// Zustandsanzeigen aus M4, M6 und M8 (Upload-Tor, Karte 6065B385): jede erscheint **und verschwindet wieder**, auch bei
/// Abbruch, Fehler und „nichts zu übernehmen“. Bildfolge `<tag>-<anzeige>-1-vorher|2-waehrend|3-nachher` mit
/// `TEST_RUNNER_SCREENSHOT_DIR`; `TEST_RUNNER_SCREENSHOT_TAG` (light|dark) stellt zugleich die Darstellung ein.
final class StateSequenceUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    private func gone(_ element: XCUIElement, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForNonExistence(timeout: 10), message, file: file, line: line)
    }

    @MainActor
    private func there(_ element: XCUIElement, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), message, file: file, line: line)
    }

    /// Kurz warten, damit Übergänge im Bild abgeschlossen sind.
    @MainActor
    private func settledShot(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 1)
        shot(app, name)
    }

    @MainActor
    private func sync(_ app: XCUIApplication) {
        app.buttons["settingsButton"].tapWhenReady()
        app.tapRevealed(app.buttons["healthSync"])
        // Der Knopf ist während des Abgleichs gesperrt.
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: app.buttons["healthSync"])
        XCTAssertEqual(XCTWaiter().wait(for: [enabled], timeout: 20), .completed, "Abgleich endet nicht")
        app.buttons["settingsDone"].tapWhenReady()
    }

    /// Offene Zuordnung (Übersicht, Verlauf), Abbruch im Zuordnen-Blatt samt gesperrtem „Zuordnen“, Posteingang
    /// „Alles zugeordnet“ erscheint und verschwindet mit der nächsten offenen Fahrt.
    @MainActor
    func testOpenAssignmentAndInboxEmptyAppearAndDisappear() {
        let tag = screenshotTag()
        let app = launch("basic", health: "twice")
        app.buttons["settingsButton"].tapWhenReady()
        app.tapRevealed(app.buttons["healthConnect"])
        there(app.element(labelContaining: "Keine Trainings sichtbar"), "verbunden, noch nichts importiert")
        app.buttons["settingsDone"].tapWhenReady()

        let link = app.buttons["inboxLink"]
        let openRow = app.buttons["activityRow.Zuordnung offen"]
        XCTAssertFalse(link.exists, "vorher kein Hinweis")
        settledShot(app, "\(tag)-offen-uebersicht-1-vorher")
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        there(app.buttons["activityRow.Tennisschläger"], "Verlauf")
        XCTAssertFalse(openRow.exists)
        settledShot(app, "\(tag)-offen-verlauf-1-vorher")
        app.buttons["activityRow.Tennisschläger"].tap()
        there(app.staticTexts["activityGearList"], "Detail")
        XCTAssertNotEqual(app.staticTexts["activityGearList"].label, "Zuordnung offen")
        settledShot(app, "\(tag)-offen-detail-1-vorher")
        app.navigationBars.buttons.firstMatch.tap()

        sync(app)
        there(openRow, "„Zuordnung offen“ im Verlauf")
        settledShot(app, "\(tag)-offen-verlauf-2-waehrend")
        openRow.tap()
        there(app.staticTexts["activityGearList"], "Detail")
        XCTAssertEqual(app.staticTexts["activityGearList"].label, "Zuordnung offen")
        settledShot(app, "\(tag)-offen-detail-2-waehrend")
        app.navigationBars.buttons.firstMatch.tap()
        app.tabBars.buttons["Übersicht"].tapWhenReady()
        there(link, "Hinweis in der Übersicht")
        settledShot(app, "\(tag)-offen-uebersicht-2-waehrend")

        // Abbruch im Blatt: nichts gebucht, die Zuordnung bleibt offen.
        link.tap()
        app.buttons["inboxChange"].firstMatch.tapWhenReady()
        let assign = app.buttons["assignConfirm"]
        there(assign, "Zuordnen-Blatt")
        if !assign.isEnabled { app.switches["gearToggle.Canyon Endurace"].flip() }
        XCTAssertTrue(assign.isEnabled, "mit Auswahl ist „Zuordnen“ frei")
        settledShot(app, "\(tag)-zuordnen-gesperrt-1-vorher")
        let selected = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH 'gearToggle.' AND value == '1'"))
        for _ in 0..<6 where selected.firstMatch.exists { selected.firstMatch.flip() }
        XCTAssertFalse(assign.isEnabled, "ohne Auswahl ist „Zuordnen“ gesperrt")
        settledShot(app, "\(tag)-zuordnen-gesperrt-2-waehrend")
        app.buttons["assignCancel"].tap()
        gone(assign, "Blatt geschlossen")
        there(app.buttons["inboxChange"].firstMatch, "Eintrag steht noch im Posteingang")
        settledShot(app, "\(tag)-zuordnen-gesperrt-3-nachher")

        func resolve() {
            let confirm = app.buttons["inboxConfirm"].firstMatch
            if confirm.waitForExistence(timeout: 3) { confirm.tap(); return }
            app.buttons["inboxChange"].firstMatch.tapWhenReady()
            app.switches["gearToggle.Canyon Endurace"].flip()
            app.buttons["assignConfirm"].tapWhenReady()
        }
        let empty = app.element(id: "inboxEmpty")
        XCTAssertFalse(empty.exists)
        settledShot(app, "\(tag)-alles-zugeordnet-1-vorher")
        resolve()
        there(empty, "„Alles zugeordnet“ erscheint")
        settledShot(app, "\(tag)-alles-zugeordnet-2-waehrend")

        // Der Posteingang bleibt offen, während in einem anderen Tab die nächste Fahrt ankommt.
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        sync(app)
        app.tabBars.buttons["Übersicht"].tapWhenReady()
        gone(empty, "„Alles zugeordnet“ verschwindet")
        there(app.buttons["inboxChange"].firstMatch, "neue offene Fahrt")
        settledShot(app, "\(tag)-alles-zugeordnet-3-nachher")
        resolve()
        there(empty, "wieder alles zugeordnet")
        app.navigationBars.buttons.firstMatch.tap()
        gone(link, "Hinweis in der Übersicht verschwindet")
        settledShot(app, "\(tag)-offen-uebersicht-3-nachher")
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        gone(openRow, "„Zuordnung offen“ verschwindet aus dem Verlauf")
        settledShot(app, "\(tag)-offen-verlauf-3-nachher")
        // Detail der zuletzt zugeordneten Fahrt: der Hinweis ist auch dort weg.
        // Oben im Verlauf stehen die Summen, darum die erste Aktivitätszeile statt der ersten Zelle.
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'activityRow.'")).firstMatch.tapWhenReady()
        let list = app.staticTexts["activityGearList"]
        there(list, "Detail")
        XCTAssertNotEqual(list.label, "Zuordnung offen")
        settledShot(app, "\(tag)-offen-detail-3-nachher")
    }

    /// Mitteilungs-Status „in den iOS-Einstellungen aus“ erscheint und verschwindet; Ruhezeit-Felder und die ganze
    /// Ruhezeit (Stufe „Aus“) erscheinen und verschwinden.
    @MainActor
    func testNotificationStatesAppearAndDisappear() {
        let tag = screenshotTag()
        let app = XCUIApplication()
        app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", "inboxOne", "-UITestNotificationSwitch",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        app.buttons["settingsButton"].tapWhenReady()
        let status = app.first(id: "notificationStatus")
        XCTAssertTrue(app.reveal(status))
        func becomes(_ text: String) {
            let found = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", text), object: status)
            XCTAssertEqual(XCTWaiter().wait(for: [found], timeout: 15), .completed, "\(text): \(status.label)")
        }
        func switchInSystemSettings() {
            XCUIDevice.shared.press(.home)
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                                 CFNotificationName("de.linolaske.eingelaufen.uitest.switchNotifications" as CFString),
                                                 nil, nil, true)
            Thread.sleep(forTimeInterval: 1)
            app.activate()
        }
        becomes("Mitteilungen sind erlaubt")
        settledShot(app, "\(tag)-mitteilung-aus-1-vorher")
        switchInSystemSettings()
        becomes("iOS-Einstellungen aus")
        XCTAssertTrue(app.reveal(status))
        settledShot(app, "\(tag)-mitteilung-aus-2-waehrend")
        switchInSystemSettings()
        becomes("Mitteilungen sind erlaubt")
        gone(app.element(labelContaining: "iOS-Einstellungen aus"), "Hinweis „aus“ verschwindet")
        XCTAssertTrue(app.reveal(status))
        settledShot(app, "\(tag)-mitteilung-frage-1-vorher")
        switchInSystemSettings()
        becomes("Eingelaufen fragt")
        XCTAssertTrue(app.reveal(status))
        settledShot(app, "\(tag)-mitteilung-frage-2-waehrend")
        switchInSystemSettings()
        becomes("Mitteilungen sind erlaubt")
        gone(app.element(labelContaining: "Eingelaufen fragt"), "Hinweis „fragt“ verschwindet")

        let toggle = app.switches["quietHoursToggle"]
        let start = app.first(id: "quietHoursStart")
        XCTAssertTrue(app.reveal(toggle))
        XCTAssertFalse(start.exists)
        settledShot(app, "\(tag)-ruhezeit-1-vorher")
        toggle.flip()
        there(start, "Uhrzeiten erscheinen")
        settledShot(app, "\(tag)-ruhezeit-2-waehrend")
        XCTAssertTrue(app.reveal(toggle))
        toggle.flip()
        gone(start, "Uhrzeiten verschwinden")
        // Stufe „Aus“ blendet die Ruhezeit ganz aus, eine andere Stufe wieder ein.
        let level = app.first(id: "notificationLevel")
        XCTAssertTrue(app.reveal(level))
        settledShot(app, "\(tag)-stufe-aus-1-vorher")
        level.tap()
        app.buttons["Aus"].firstMatch.tapWhenReady()
        gone(toggle, "Ruhezeit verschwindet bei „Aus“")
        settledShot(app, "\(tag)-stufe-aus-2-waehrend")
        level.tap()
        app.buttons["Nur Zuordnung"].firstMatch.tapWhenReady()
        there(toggle, "Ruhezeit ist wieder da")
        XCTAssertTrue(app.reveal(status))
        // Endbild nach allen Wechseln: kein Hinweis „aus“/„fragt“, keine Uhrzeiten.
        for name in ["stufe-aus", "ruhezeit", "mitteilung-aus", "mitteilung-frage"] { settledShot(app, "\(tag)-\(name)-3-nachher") }
    }

    /// „Keine Regeln“: erscheint, verschwindet mit der gemerkten Regel, kommt nach dem Löschen zurück.
    @MainActor
    func testRulesEmptyStateAppearsAndDisappears() {
        let tag = screenshotTag()
        let app = launch("inboxOne")
        app.buttons["settingsButton"].tapWhenReady()
        let none = app.element(labelContaining: "Keine Regeln")
        XCTAssertTrue(app.reveal(app.buttons["rulesLink"]))
        XCTAssertTrue(app.buttons["rulesLink"].label.contains("Keine"))
        settledShot(app, "\(tag)-keine-regeln-1-vorher")
        app.buttons["rulesLink"].tap()
        there(none, "Leerzustand Regeln")
        settledShot(app, "\(tag)-keine-regeln-2-waehrend")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["settingsDone"].tapWhenReady()
        let link = app.buttons["inboxLink"]
        XCTAssertTrue(app.reveal(link))
        link.tap()
        let remember = app.switches["inboxRemember"].firstMatch
        there(remember, "Merken")
        remember.flip()
        app.buttons["inboxConfirm"].firstMatch.tap()
        there(app.element(id: "inboxEmpty"), "zugeordnet")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["settingsButton"].tapWhenReady()
        XCTAssertTrue(app.reveal(app.buttons["rulesLink"]))
        XCTAssertFalse(app.buttons["rulesLink"].label.contains("Keine"), app.buttons["rulesLink"].label)
        app.buttons["rulesLink"].tap()
        let rule = app.switches["ruleToggle"].firstMatch
        there(rule, "gemerkte Regel")
        gone(none, "Leerzustand verschwindet")
        settledShot(app, "\(tag)-keine-regeln-3-nachher")
        rule.swipeLeft()
        app.buttons["Löschen"].firstMatch.tapWhenReady()
        there(none, "nach dem Löschen wieder leer")
    }

    /// Leerzustand Sets: bleibt nach „Abbrechen“, verschwindet mit dem ersten Set, kommt nach dem Löschen zurück.
    /// „Speichern“ ist ohne Name und Auswahl gesperrt.
    @MainActor
    func testPresetsEmptyStateAppearsAndDisappears() {
        let tag = screenshotTag()
        let app = launch("basic")
        app.buttons["settingsButton"].tapWhenReady()
        let none = app.element(labelContaining: "Ein Set bündelt Teile, die du oft")
        XCTAssertTrue(app.reveal(app.buttons["presetsLink"]))
        settledShot(app, "\(tag)-keine-sets-1-vorher")
        app.buttons["presetsLink"].tap()
        there(none, "Leerzustand Sets")
        settledShot(app, "\(tag)-keine-sets-2-waehrend")
        settledShot(app, "\(tag)-set-speichern-gesperrt-1-vorher")
        app.buttons["presetAdd"].tapWhenReady()
        let save = app.buttons["presetSave"]
        there(save, "Neues Set")
        XCTAssertFalse(save.isEnabled)
        settledShot(app, "\(tag)-set-speichern-gesperrt-2-waehrend")
        app.navigationBars["Neues Set"].buttons["Abbrechen"].tap()
        gone(save, "Blatt geschlossen")
        there(none, "Abbrechen legt nichts an")
        app.buttons["presetAdd"].tapWhenReady()
        let name = app.textFields["presetName"]
        name.tapWhenReady()
        name.typeText("Pendeln")
        app.switches["presetMember.Canyon Endurace"].flip()
        XCTAssertTrue(save.isEnabled)
        settledShot(app, "\(tag)-set-speichern-gesperrt-3-nachher")
        save.tap()
        let created = app.first(id: "preset.Pendeln")
        there(created, "neues Set")
        gone(none, "Leerzustand verschwindet")
        settledShot(app, "\(tag)-keine-sets-3-nachher")
        created.swipeLeft()
        app.buttons["Löschen"].firstMatch.tapWhenReady()
        there(none, "nach dem Löschen wieder leer")
    }

    /// Import: Fehlermeldung bei fremder Datei, „Nicht übernehmbar“ und „Hinweise“ erscheinen und sind bei der nächsten,
    /// gültigen Datei weg; nach jedem Abbruch ist der Bestand unverändert.
    @MainActor
    func testImportErrorAndHintStatesAppearAndDisappear() {
        let tag = screenshotTag()
        let app = XCUIApplication()
        app.launchArguments = ["-EingelaufenInMemory", "-UITestFixture", "basic", "-UITestImport", "broken,invalid,hints,valid",
                               "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        func openSettings() { if !app.navigationBars["Einstellungen"].exists { app.buttons["settingsButton"].tapWhenReady() } }
        func tapImport() { openSettings(); app.tapRevealed(app.buttons["importBackup"]) }
        func cancelPreview() {
            app.buttons["previewCancel"].tapWhenReady()
            gone(app.navigationBars["Vorschau"], "Vorschau geschlossen")
        }
        openSettings()
        XCTAssertTrue(app.reveal(app.buttons["importBackup"]))
        settledShot(app, "\(tag)-datei-fehler-1-vorher")
        app.buttons["importBackup"].tap()
        let alert = app.alerts.firstMatch
        there(alert, "Fehlermeldung")
        there(app.element(labelContaining: "kein Eingelaufen-Backup"), "Meldung erklärt den Fehler")
        // Karte 2A18F69D: die Meldung gehört ins Einstellungen-Blatt, das offen bleibt.
        XCTAssertTrue(app.navigationBars["Einstellungen"].exists, "Blatt ist während der Meldung offen")
        settledShot(app, "\(tag)-datei-fehler-2-waehrend")
        alert.buttons["OK"].tap()
        gone(alert, "Meldung verschwindet")
        XCTAssertTrue(app.navigationBars["Einstellungen"].waitForExistence(timeout: 3), "Blatt ist danach noch offen")
        XCTAssertTrue(app.buttons["importBackup"].isHittable, "gleich wieder wählbar")
        settledShot(app, "\(tag)-datei-fehler-3-blatt-offen")
        app.buttons["settingsDone"].tap()
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        XCTAssertTrue(app.reveal(app.buttons["gear.Tennisschläger"]), "Bestand unverändert")
        settledShot(app, "\(tag)-datei-fehler-3-nachher")

        let errors = app.first(id: "previewErrors")
        let hint = app.element(labelContaining: "Fotos sind in diesem Backup nicht enthalten")
        openSettings()
        XCTAssertTrue(app.reveal(app.buttons["importBackup"]))
        settledShot(app, "\(tag)-nicht-uebernehmbar-1-vorher")
        tapImport()
        there(errors, "„Nicht übernehmbar“")
        XCTAssertFalse(app.buttons["restoreConfirm"].isEnabled, "„Importieren“ ist gesperrt")
        XCTAssertFalse(app.element(id: "restoreMode").exists)
        settledShot(app, "\(tag)-nicht-uebernehmbar-2-waehrend")
        cancelPreview()
        gone(errors, "weg nach Abbrechen")

        openSettings()
        settledShot(app, "\(tag)-hinweise-1-vorher")
        tapImport()
        there(hint, "„Hinweise“")
        XCTAssertFalse(errors.exists)
        XCTAssertTrue(app.buttons["restoreConfirm"].isEnabled)
        settledShot(app, "\(tag)-hinweise-2-waehrend")
        cancelPreview()
        gone(hint, "weg nach Abbrechen")

        tapImport()
        there(app.element(id: "previewCount.gear"), "gültige Datei")
        XCTAssertFalse(errors.exists, "gültige Datei: kein „Nicht übernehmbar“")
        XCTAssertFalse(hint.exists, "gültige Datei: keine Hinweise")
        XCTAssertTrue(app.buttons["restoreConfirm"].isEnabled)
        settledShot(app, "\(tag)-nicht-uebernehmbar-3-nachher")
        settledShot(app, "\(tag)-hinweise-3-nachher")
        cancelPreview()
        app.buttons["settingsDone"].tapWhenReady()
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        for name in ["Canyon Endurace", "Radschuhe", "Laufschuhe Pegasus", "Tennisschläger"] {
            XCTAssertTrue(app.reveal(app.buttons["gear.\(name)"]), "Bestand unverändert: \(name)")
            XCTAssertEqual(app.buttons.matching(identifier: "gear.\(name)").count, 1, "Bestand unverändert: \(name)")
        }
    }

    /// „Aktivität nicht gefunden“: das offene Training wird in Health gelöscht, nach der Rückkehr zur App erscheint die
    /// Anzeige; zurück im Verlauf ist sie weg und das Training fehlt.
    @MainActor
    func testActivityNotFoundAppearsAndDisappears() {
        let tag = screenshotTag()
        let app = launch("empty", health: "workouts")
        app.buttons["settingsButton"].tapWhenReady()
        app.tapRevealed(app.buttons["healthConnect"])
        there(app.element(labelContaining: "Abgeglichen"), "importiert")
        app.buttons["settingsDone"].tapWhenReady()
        app.tabBars.buttons["Verlauf"].tapWhenReady()
        let run = app.buttons.matching(NSPredicate(format: "label CONTAINS '7,5 km'")).firstMatch
        run.tapWhenReady()
        there(app.buttons["changeGear"], "Aktivität offen")
        let missing = app.element(labelContaining: "Aktivität nicht gefunden")
        XCTAssertFalse(missing.exists)
        settledShot(app, "\(tag)-nicht-gefunden-1-vorher")
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 1)
        app.activate()
        there(missing, "„Aktivität nicht gefunden“")
        settledShot(app, "\(tag)-nicht-gefunden-2-waehrend")
        app.navigationBars.buttons.firstMatch.tap()
        gone(missing, "Anzeige verschwindet")
        gone(run, "gelöschtes Training fehlt im Verlauf")
        settledShot(app, "\(tag)-nicht-gefunden-3-nachher")
    }

    /// Rückfragen vor dem Löschen und vor dem Export: erscheinen, verschwinden beim Abbrechen, nichts ändert sich.
    @MainActor
    func testDeleteAndExportConfirmationsCancelWithoutChanges() {
        let tag = screenshotTag()
        let app = launch("basic")
        func check(_ trigger: XCUIElement, _ confirmID: String, _ name: String) {
            if !(trigger.waitForExistence(timeout: 2) && trigger.isHittable) { XCTAssertTrue(app.reveal(trigger)) }
            settledShot(app, "\(tag)-\(name)-1-vorher")
            trigger.tap()
            let confirm = app.sheets.firstMatch.buttons[confirmID].firstMatch
            there(confirm, "Rückfrage \(name)")
            settledShot(app, "\(tag)-\(name)-2-waehrend")
            dismissDialog(app)
            gone(confirm, "Rückfrage verschwindet")
        }
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        app.tapRevealed(app.buttons["gear.Tennisschläger"])
        app.openMore()
        check(app.buttons["detailDelete"], "confirmDeleteGear", "teil-loeschen")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.reveal(app.buttons["gear.Tennisschläger"]), "Teil ist noch da")
        settledShot(app, "\(tag)-teil-loeschen-3-nachher")

        app.tabBars.buttons["Verlauf"].tapWhenReady()
        app.buttons["activityRow.Laufschuhe Pegasus"].tapWhenReady()
        check(app.buttons["activityDelete"], "confirmDeleteActivity", "aktivitaet-loeschen")
        app.navigationBars.buttons.firstMatch.tap()
        there(app.buttons["activityRow.Laufschuhe Pegasus"], "Aktivität ist noch da")
        settledShot(app, "\(tag)-aktivitaet-loeschen-3-nachher")

        app.buttons["settingsButton"].tapWhenReady()
        check(app.buttons["exportBackup"], "exportConfirm", "export-hinweis")
        check(app.buttons["deleteAllData"], "confirmDeleteAll", "alles-loeschen")
        app.buttons["settingsDone"].tapWhenReady()
        app.tabBars.buttons["Ausrüstung"].tapWhenReady()
        there(app.buttons["gear.Canyon Endurace"], "Bestand ist noch da")
        settledShot(app, "\(tag)-alles-loeschen-3-nachher")
        settledShot(app, "\(tag)-export-hinweis-3-nachher")
    }
}
