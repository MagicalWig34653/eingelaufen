# Review-Unterlagen: Offline-Betrieb und App-Prüfung (M9.6)

Entwurf für Lino. **Nichts davon ist in App Store Connect eingetragen**, nichts ist eingereicht; das macht Lino.

## 1. Läuft die App ohne Netz?

Ja. Die App enthält keinen Code, der eine Verbindung aufbaut: kein Konto, kein Server, keine Analyse, keine Fremdbibliotheken. Alle Daten liegen auf dem iPhone.

| Was geprüft wird | Wie | Wann |
|---|---|---|
| Kein Netzwerk-Code in App, Widget und Rechenkern | `ReviewReadinessTests` durchsucht die Quelltexte | bei jeder Änderung (GitHub, „GearCore“) |
| Keine Netzwerk-, Push- oder iCloud-Berechtigung, kein Fremdpaket | derselbe Test (`Eingelaufen.entitlements`, `project.yml`) | bei jeder Änderung |
| Die fertig gebaute App (Release) bindet kein Netzwerk-Framework ein und ruft keine Netzwerk-Funktion auf | `scripts/check_offline.sh` | GitHub-Lauf „App“ |
| Die laufende App öffnet keine Internet-Verbindung | `scripts/watch_sockets.sh` sieht während der Bedienabläufe jede Sekunde nach | GitHub-Lauf „App“ |

Die Ergebnisse stehen im Protokoll des Laufs „App“, die Bildschirmfotos liegen als Anhang `review-pictures` daran (3 Tage). Bei rotem Lauf hängt zusätzlich `offline-proof` an (3 Tage). Den Lauf startet `gh workflow run app.yml`.

**Letzter Nachweis (25.12.2026, Lauf 51722627896, Stand 11a9096):** 2 Programme (App, Widget) ohne Netzwerk-Code; 684 Messungen der laufenden App, 0 Internet-Verbindungen; 137 App-Tests grün.

**Grenzen:**
- Die Messungen oben stammen aus dem Simulator. **Am iPhone im Flugmodus** hat Lino am 25.12.2026 geprüft (App öffnen, Aktivität eintragen, Ausrüstung ansehen): „Ja, alles geht“. Das Sichern eines Backups im Flugmodus war nicht Teil der Prüfung.
- iOS selbst kann für die App Netz nutzen, ohne dass die App es tut: Apple Health gleicht mit iCloud und Uhr ab; wählst du beim Sichern oder Wiederherstellen iCloud Drive, überträgt die Dateien-App.

## 2. Backup-Rundreise

Export und Wiederherstellen auf einem leeren „neuen Gerät“ stellt Bestand, Montagen, Regeln, Wartung, Posteingang und Foto wieder her: Test T-14 im Rechenkern und `BackupServiceTests.roundTripWithPhotos` in den App-Tests (voller Lauf auf GitHub). Die Bedien-Tests mit den iOS-Dateidialogen (`DataUITests`) gehören nicht zum GitHub-Lauf „App“; sie liefen zuletzt am 11.12.2026 im vollen Lauf am Mac (74 UI-Tests grün, `docs/STATUS.md`). Sichern- und Öffnen-Dialog nutzt auf GitHub der Lauf „New iPhone“ (Abschnitt 8); auf frischen GitHub-Simulatoren erscheint der Sichern-Dialog teils erst nach mehr als 15 Sekunden, der Test wartet deshalb bis zu 60.

## 3. Privacy Manifest

`App/Resources/PrivacyInfo.xcprivacy` und `Widgets/PrivacyInfo.xcprivacy`: kein Tracking, keine erhobenen Daten, keine „Required Reason“-API. Der Test vergleicht das mit dem Code (UserDefaults, Dateizeitstempel, Systemlaufzeit, Speicherplatz, Tastaturen) und wird rot, sobald eine davon dazukommt.

## 4. HealthKit-Begründungen (so im Build)

Lesen (`NSHealthShareUsageDescription`):

> Eingelaufen liest deine Trainings (Sportart, Zeit, Dauer, Distanz), damit deine Ausrüstung mitzählt. Es wird nichts in Health geschrieben und nichts hochgeladen.

Schreiben (`NSHealthUpdateUsageDescription`, nur vorsorglich; die App fragt nie ein Schreibrecht an):

> Eingelaufen schreibt keine Daten in Apple Health.

## 5. App-Privacy-Angaben (Entwurf für App Store Connect)

| Feld | Angabe |
|---|---|
| Datenerhebung | **„Daten werden nicht erfasst“** (Data Not Collected) |
| Tracking | Nein |
| Begründung | Apple zählt als „erfasst“ nur, was das Gerät verlässt und für uns zugänglich ist. Trainings, Ausrüstung und Kosten bleiben auf dem iPhone und im eigenen iPhone-Backup des Nutzers; eine Export-Datei sichert nur der Nutzer selbst. |
| Verschlüsselung (Export Compliance) | keine eigene (`ITSAppUsesNonExemptEncryption = NO`, im Build) |

## 6. Review-Notizen (Entwurf, zum Einfügen auf Englisch)

```
Eingelaufen tracks the usage and maintenance of sports equipment (bikes, shoes, components).

- No account or sign-in. All features are available right after onboarding.
- Works fully offline. The app has no server, no analytics and no third-party SDKs; data stays on the device.
- Apple Health (optional): read access to workouts and distances only, used to add distance and time to the
  user's equipment. The app never writes to Health. You can skip this step and add activities by hand.
- To try it: finish onboarding, choose "Später" for Apple Health, add a bike, then "Aktivität eintragen".
- Live Activity: shows workouts that still need to be assigned to equipment (needs imported workouts).
- Background delivery is used to pick up new workouts so they can be assigned.
- Local notifications (optional, no push): permission is requested only after onboarding, once a workout is waiting
  to be assigned or a maintenance reminder is switched on. The app is fully usable without it.
- Device backup: the app's data is part of the standard iOS device backup (iCloud Backup or computer backup). This
  includes the workouts read from Apple Health (date, time, sport, duration, distance) together with the user's
  equipment and maintenance records, so that nothing is lost when the user moves to a new iPhone. The app itself does
  not sync or upload anything and has no iCloud entitlement.
- Export: "Einstellungen" > "Daten" > "Backup exportieren" writes an unencrypted JSON file to a location the user picks.
- The app's interface is German.
```

## 7. Datenschutzerklärung (Entwurf; Apple verlangt bei HealthKit eine erreichbare Adresse)

> **Datenschutz bei Eingelaufen.** Eingelaufen speichert deine Ausrüstung, Aktivitäten, Wartungen und Kosten auf deinem iPhone, nicht bei uns. Es gibt kein Konto, keinen Server, keine Werbung und keine Analyse; wir erhalten keine Daten von dir. Wenn du Apple Health verbindest, liest die App Trainings und Distanzen und schreibt nichts nach Health. Ein Backup erstellst nur du; die Datei ist nicht verschlüsselt und liegt dort, wo du sie speicherst. Die Daten der App, auch die aus Apple Health gelesenen Trainings, sind Teil deines iPhone-Backups (iCloud oder Computer), wenn du es eingeschaltet hast; so sind sie auf einem neuen iPhone wieder da. Löschen: Einstellungen › Daten › „Alle App-Daten löschen“, oder die App entfernen. Verantwortlich: *[Name und Kontakt einsetzen]*.

## 8. iPhone-Backup: alle Daten, auch Trainings (Lino 26.12.2026)

**Im Backup** (iCloud und Computer) liegt alles, was die App speichert, im Ordner „Application Support“: Datenbank samt Nebendateien (darin auch die aus Apple Health gelesenen Trainings mit Zeit, Sportart, Dauer und Distanz), Fotos und die Merkliste der Live Activity. Die App gleicht nichts selbst mit iCloud ab: keine iCloud-Berechtigung, kein CloudKit. Build 12 hatte den Ordner ausgenommen; die App räumt dieses Kennzeichen bei jedem Start ab.

**Risiko bei der Prüfung:** Richtlinie 5.1.3(ii) sagt, dass Apps keine persönlichen Gesundheitsinformationen in iCloud speichern dürfen. Ob Apple das iOS-Gerätebackup darunter fasst, ist offen. Lino hat entschieden, es so einzureichen. Lehnt Apple ab: Wortlaut an Lino, Rückweg ist der Ausschluss aus PR 12.

**Neues iPhone:** Die App ist mit allen Daten wieder da, fragt bei früher verbundenem Health nach der Freigabe und liest Health von vorn. Trainings, die dort eine neue Kennung haben, erkennt sie an Quell-App, Sportart, Beginn und Ende und legt sie nicht doppelt an.

Tests: `BackupExclusionTests` (nichts ausgenommen, auch nach Build 12), `NewPhoneImportTests` (Kern und App), `NewPhoneUITests` über `scripts/newphone.sh` (Lauf „New iPhone“).

**Grenzen:**
- Geprüft ist im Simulator ein nachgestellter Gerätewechsel (nur die Dateien übernommen, die ein Backup enthält), nicht ein echtes iCloud-Backup oder die Direktübertragung von iPhone zu iPhone.
- Ob Health auf dem neuen iPhone dieselben Kennungen vergibt und ob sich die Geräte-Kennung der App ändert, ist am Gerät ungeprüft.
- Die vom Nutzer gesicherte Export-Datei liegt dort, wo sie gespeichert wird (auch iCloud Drive, wenn er das wählt).

## 9. Offen

1. Lino: Datenschutzerklärung veröffentlichen und Adresse samt Support-Adresse in App Store Connect eintragen.
2. Lino: Abschnitte 5 und 6 in App Store Connect eintragen.
