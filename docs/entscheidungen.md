# Entscheidungen

Kurze ADRs: vor neuer Arbeit lesen, keine zweite Lösung für ein schon gelöstes Problem bauen. Linos Entscheidungen E-01…E-04 stehen mit Wortlaut in [PLAN.md](PLAN.md) Abschnitt 6, Planungsannahmen P-xx in Abschnitt 5.

| Datum | Entscheidung | Grund |
|---|---|---|
| 21.11.2026 | Deployment Target iOS 26+ (E-02, Lino). | Aktuelle SwiftData/ActivityKit. |
| 23.11.2026 | Name „Eingelaufen“, Bundle-ID `de.linolaske.eingelaufen` (E-01, Lino). | Namensrecherche. |
| 23.11.2026 | Repo `eingelaufen`, öffentlich, AGPL-3.0-or-later (E-03, Lino). | Wie CarbStock. |
| 23.11.2026 | Rechenlogik in `GearCore`, ein Schreiber (`PersistenceActor`), Ledger ist abgeleitet. | Testbar ohne Simulator, keine widersprüchlichen Summen (ARCHITEKTUR.md). |
| 30.11.2026 | Große Listen werden mit Bestand in echter Größe gemessen, je Schritt < 250 ms (`ResponsivenessUITests`). | TestFlight-Rückmeldung: Hänger. |
| 10.12.2026 | Der Verlauf (S06) rechnet in `HistoryQuery` (GearCore): Timeline, Filter, Summen. | Eine Stelle für Liste und Summen; die Summen gelten immer genau für das, was die Liste zeigt. |
| 10.12.2026 | Montagen, Ausbauten und Austausche kommen im Verlauf aus den vorhandenen Wartungsereignissen (`partInstalled`/`partRemoved`/`partReplaced`), nicht aus `Installation`. | `ComponentPlanner` schreibt sie schon; keine zweite Quelle. |
| 11.12.2026 | Welches Teil ein Montage-Ereignis betrifft, liest `HistoryQuery` aus der `Installation` mit gleichem Elternteil und Zeitstempel (je Ereignis eine Montage), kein neues Feld am Ereignis. | Gilt sofort für vorhandene Daten, ohne Schema- und Sicherungsformat-Änderung; `ComponentPlanner` schreibt beides mit demselben Zeitpunkt. Grenze: Austausch und separater Einbau am selben Elternteil in derselben Sekunde könnten die Namen tauschen. |
| 10.12.2026 | Filter „Ausrüstung“: Aktivitäten über das Ledger (also auch die Nutzung montierter Teile, mit der Distanz des jeweiligen Segments), Wartungen die des Gegenstands selbst; seit 11.12. dazu Einbau, Ausbau und Austausch des Gegenstands, die am Elternteil gebucht sind. | Die Kette hat Kilometer, ohne selbst zugeordnet zu sein; die Wartung des Rads ist keine Wartung der Kette, ihr Einbau ins Rad schon (Abnahme M9.1). |
| 10.12.2026 | Filter „Sport“ gilt für Wartungen über die Sportkategorie der Ausrüstung. | Wartungen haben keine eigene Sportart. |
| 10.12.2026 | Zeitraum als feste Auswahl (7 Tage, 30 Tage, 12 Monate, dieses Jahr), kein freier Datumsbereich. | Deckt S06 ab, ein Tipp statt zwei Datumsrädern; freier Bereich bei Bedarf nachrüstbar. |
| 10.12.2026 | Fehlt einer Aktivität die Distanz, heißt die Summe „unvollständig“; ohne Aktivitäten steht gar keine Distanz da. | Fehlende Werte sind `nil`, nie `0`. |
| 18.12.2026 | Kosten (M9.2): `CostSummary` im Kern; Gesamtkosten je Gegenstand = Kaufpreis + erfasste Wartungskosten des Gegenstands selbst (Teile zählen für sich, keine Doppelzählung; seit Abnahme 18.12. stehen sie unter ihrem Rad (jüngste Montage), Rad-„Gesamt“ und Kosten/km rechnen mit Teilen, die Gesamtsumme zählt nichts doppelt). Gegenstände ganz ohne Betrag erscheinen nicht, sondern als Zahl „ohne Kosten“. | Eine Stelle für Ansicht und Detail; SPEC 8.5. |
| 18.12.2026 | Kosten pro km nur bei gemessener, vollständiger Distanz > 0; bei fehlender, unvollständiger oder geschätzter Distanz steht der Grund statt einer Zahl. Fehlt der Kaufpreis, wird ohne ihn gerechnet und das steht dabei. | Fehlende Werte sind nie 0; unvollständige Distanz ließe Kosten/km zu hoch erscheinen. |
| 18.12.2026 | Kaufpreis ist `GearItem.purchasePriceMinor` (Cent, `nil` = nicht erfasst, `0` = geschenkt), neu in `SchemaV3` (leichtgewichtig V2 → V3), im Backup v1 als optionales Feld (alte Dateien bleiben lesbar). Keine eigene Währung: wie die Wartungskosten die Gerätewährung (Locale). | V2 liegt in TestFlight-Builds, also neue Version statt Änderung; Währung pro Betrag wäre in V1 ohne Bedarf. |
| 18.12.2026 | Kostenansicht filtert nach Zeitraum und Sportart (`CostFilter`, Zeiträume wie im Verlauf). Wartungskosten zählen nach Wartungsdatum, ein Kaufpreis nur mit Kaufdatum im Zeitraum (es gibt noch keine Eingabe für das Kaufdatum, im Zeitraum zählt er also meist nicht; die Ansicht sagt das). Distanz im Zeitraum kommt aus dem Ledger, ohne Zeitraum aus den gespeicherten Lebenssummen. | Abnahme 18.12.: Karte verlangt Summe je Zeitraum und Filter; ein Kaufpreis lässt sich nicht auf Zeiträume verteilen, ohne zu raten. |
| 18.12.2026 | Ungültiger Kaufpreis zeigt „Bitte gib einen Betrag wie 129,90 ein.“, statt still zu verwerfen. | Abnahme 18.12. |

| 23.12.2026 | Neues Design nach Vorlage „Eingelaufen, Oberfläche“ (Karte BCDD7EF9): warmes Papier, Petrol, Bahn-Rot, hell/dunkel; Überschriften in „Anybody“ (OFL, Lizenz im Bundle), Fließtext SF, native Leiste (Lino 22.12.: „Gerne so bauen. Gefällt mir“). | Teil 1: Grundlage, Übersicht, Icon. Die übrigen Ansichten folgen. |
| 23.12.2026 | App-Icon ist Entwurf 5 „Bahn-E“ (Lino 22.12.), ersetzt A „Profil“ vom 25.11. | Neues Design. |
| 23.12.2026 | Eine Runde der Bahn = eigene Grenze (Intervall oder Messgrenze), nie echter Verschleiß. Ohne Grenze oder mit lückenhaften Daten „Nicht beurteilbar“. | Grundregel der Karte, T-09. |
| 23.12.2026 | Übersicht zeigt bis zu vier Bahnen samt Liste (vorher höchstens drei Hinweise, SPEC S02); die beiden Zähler „Ausrüstung/Aktivitäten“ entfallen, „Zuletzt verwendet“, „Letzte Aktivität“ und „Kosten“ bleiben darunter. | Die neuere, verbindliche Vorlage geht vor; alle Funktionen bleiben erreichbar. |
