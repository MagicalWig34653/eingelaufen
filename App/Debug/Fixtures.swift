#if DEBUG
import Foundation
import GearCore

/// Feste Daten für UI-Tests (`-UITestFixture <name>`), nur in Debug-Builds. Alle Zeitpunkte liegen absolut in der Vergangenheit.
enum Fixtures {
    /// 1. November 2026, 00:00 UTC.
    static let base = Date(timeIntervalSince1970: 1_793_491_200)
    static func at(day: Double, hour: Double = 9) -> Date { base.addingTimeInterval(day * 86_400 + hour * 3_600) }

    static func apply(_ name: String, to persistence: PersistenceActor) async {
        switch name {
        case "empty":
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [], health: .later)), now: at(day: 0))
        case "basic":
            try? await persistence.load(basic)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .later)), now: at(day: 0))
        case "nested":
            try? await persistence.load(nested)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling], health: .later)), now: at(day: 0))
        case "inbox":
            try? await persistence.load(inbox)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling], health: .later)), now: at(day: 0))
        case "inboxOne":
            try? await persistence.load(inboxOne)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling], health: .later)), now: at(day: 0))
        case "maintenance":
            try? await persistence.load(maintenance)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling], health: .later)), now: at(day: 0))
        case "history":
            try? await persistence.load(history)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .later)), now: at(day: 0))
        case "costs":
            try? await persistence.load(costs)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .later)), now: at(day: 0))
        case "large":
            try? await persistence.load(large)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .later)), now: at(day: 0))
        case "huge":
            try? await persistence.load(huge)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .later)), now: at(day: 0))
        case "paging":
            try? await persistence.load(paging)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling], health: .later)), now: at(day: 0))
        case "phoneChange":
            // The old iPhone of the backup test: Health connected, three imported workouts and one entered by hand.
            try? await persistence.load(phoneChange)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .connected,
                                                                                  importWindow: .all)), now: at(day: 0))
        case "design":
            try? await persistence.load(design)
            _ = try? await persistence.apply(.completeOnboarding(OnboardingChoice(categories: [.cycling, .running], health: .later)), now: at(day: 0))
        default:
            break   // „fresh“: frischer Start mit Onboarding
        }
    }

    /// Bike with chain and running shoes, as `DebugHealthSource` "phoneChange" and "phoneChangeRestored" know them.
    static var phoneChange: GearDataset {
        let bike = GearItem(name: "Canyon Endurace", createdAt: at(day: 0), category: .cycling, subtype: .roadBike)
        let chain = GearItem(name: "Kette", createdAt: at(day: 0), category: .cycling)
        let shoes = GearItem(name: "Laufschuhe Pegasus", createdAt: at(day: 0), category: .running, subtype: .roadRunning)
        var d = GearDataset()
        d.gear = [bike, chain, shoes]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
        d.installations = [Installation(parentGearID: bike.id, childGearID: chain.id, startedAt: at(day: 0))]
        let workouts: [(String?, GearItem, Double, Double, Double)] = [
            ("ui-old-ride", bike, 1, 70, 31), ("ui-ride", bike, 2, 95, 42.3), ("ui-run", shoes, 4, 40, 7.5), (nil, bike, 6, 30, 12),
        ]
        for (sourceID, gear, day, minutes, km) in workouts {
            let a = ActivityRecord(source: sourceID == nil ? .manual : .healthKit, sourceID: sourceID,
                                   sportType: gear.category.defaultSportType, startAt: at(day: day),
                                   endAt: at(day: day).addingTimeInterval(minutes * 60), distanceMeters: km * 1_000,
                                   durationSeconds: minutes * 60, sourceName: sourceID == nil ? nil : "Testuhr")
            d.activities.append(a)
            d.assignments.append(ActivityGearAssignment(activityID: a.id, gearID: gear.id, origin: .manual, createdAt: at(day: day)))
        }
        d.maintenanceEvents = [MaintenanceEvent(gearID: chain.id, kind: .lubricated, performedAt: at(day: 3), costMinor: 450)]
        d.maintenanceRules = [MaintenanceRule(gearID: chain.id, kind: .lubricated, metric: .distance, intervalValue: 100_000)]
        return d
    }

    /// Content of the design template: two pairs of shoes, a road bike with parts, distances near their limits, two open activities.
    static var design: GearDataset {
        func item(_ name: String, _ category: SportCategory, _ subtype: SportSubtype?) -> GearItem {
            GearItem(name: name, createdAt: at(day: 0), category: category, subtype: subtype)
        }
        let blue = item("Blaue Laufschuhe", .running, .roadRunning), trail = item("Trailschuhe", .running, .trailRunning)
        let bike = item("Rennrad", .cycling, .roadBike)
        let boots = item("Alte Wanderschuhe", .walkingHiking, .hiking)
        let chain = item("Kette", .cycling, nil), tire = item("Hinterreifen", .cycling, nil), cassette = item("Kassette", .cycling, nil)
        var d = GearDataset()
        d.gear = [blue, trail, boots, bike, chain, tire, cassette]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
        d.installations = [chain, tire, cassette].map { Installation(parentGearID: bike.id, childGearID: $0.id, startedAt: at(day: 0)) }
        for (day, km, gear, sport) in [(2.0, 2_808.0, bike, SportCategory.cycling), (4, 312, bike, .cycling),
                                       (5, 655, blue, .running), (6, 214, trail, .running)] {
            let a = ActivityRecord(source: .manual, sportType: sport.defaultSportType, startAt: at(day: day),
                                   endAt: at(day: day).addingTimeInterval(5_400), distanceMeters: km * 1_000, durationSeconds: 5_400)
            d.activities.append(a)
            d.assignments.append(ActivityGearAssignment(activityID: a.id, gearID: gear.id, origin: .manual, createdAt: at(day: day)))
        }
        for (day, km, sport, shoe) in [(8.0, 8.4, SportCategory.running, blue), (7, 62.3, .cycling, bike)] {
            let a = ActivityRecord(source: .healthKit, sourceID: "design-\(Int(km))", sportType: sport.defaultSportType,
                                   startAt: at(day: day), endAt: at(day: day).addingTimeInterval(2_760),
                                   distanceMeters: km * 1_000, durationSeconds: 2_760, sourceName: "Uhr")
            d.activities.append(a)
            d.pendings.append(PendingAssignment(activityID: a.id, state: .unresolved, candidateGearIDs: [shoe.id],
                                                reason: .multipleCandidates, confidence: .none, createdAt: at(day: day)))
        }
        d.maintenanceEvents = [MaintenanceEvent(gearID: chain.id, kind: .lubricated, performedAt: at(day: 3))]
        d.maintenanceRules = [
            MaintenanceRule(gearID: chain.id, kind: .lubricated, metric: .distance, intervalValue: 300_000, warningLeadValue: 50_000),
            MaintenanceRule(gearID: blue.id, kind: .inspected, metric: .distance, intervalValue: 700_000, warningLeadValue: 100_000),
            MaintenanceRule(gearID: tire.id, kind: .inspected, metric: .distance, intervalValue: 3_500_000, warningLeadValue: 500_000),
            MaintenanceRule(gearID: trail.id, kind: .inspected, metric: .distance, intervalValue: 600_000, warningLeadValue: 100_000),
            MaintenanceRule(gearID: cassette.id, kind: .inspected, metric: .distance, intervalValue: 9_000_000, warningLeadValue: 500_000),
        ]
        return d
    }

    /// Bestand in der Größe der TestFlight-Rückmeldung (Karte 91BB6798), alles erfunden: 1503 Fahrten und Läufe,
    /// davon 804 offen (jede zweite mit Vorschlag), die übrigen 699 zugeordnet, dazu Räder, Schuhe, Helm und Regeln.
    static var large: GearDataset { stock(activities: 1_503, open: 804, perDay: 1) }

    /// M9.3 (docs/PLAN.md): 10,000 activities, 1,000 of them open, 1,000 maintenance events, all invented.
    static var huge: GearDataset {
        var d = stock(activities: 10_000, open: 1_000, perDay: 4)
        let kinds: [MaintenanceKind] = [.cleaned, .lubricated, .inspected, .repaired]
        d.maintenanceEvents = (0..<1_000).map { i in
            MaintenanceEvent(gearID: d.gear[i % d.gear.count].id, kind: kinds[i % kinds.count],
                             performedAt: at(day: -Double(i) * 2 - 1), costMinor: i % 5 == 0 ? 1_500 : nil)
        }
        return d
    }

    private static func stock(activities: Int, open: Int, perDay: Int) -> GearDataset {
        func item(_ name: String, _ category: SportCategory, _ subtype: SportSubtype?) -> GearItem {
            GearItem(name: name, createdAt: at(day: -1_600), category: category, subtype: subtype)
        }
        let bikes = [item("Canyon Endurace", .cycling, .roadBike), item("Cube Agree", .cycling, .roadBike), item("Stadtrad", .cycling, nil)]
        let shoes = [item("Laufschuhe Pegasus", .running, .roadRunning), item("Laufschuhe Ghost", .running, .roadRunning)]
        let extras = [item("Helm", .cycling, nil), item("Radschuhe", .cycling, nil), item("Kette", .cycling, nil)]
        var d = GearDataset()
        d.gear = bikes + shoes + extras
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: -1_600)) }
        d.installations = [Installation(parentGearID: bikes[0].id, childGearID: extras[2].id, startedAt: at(day: -1_600))]
        for i in 0..<activities {
            let cycling = i % 3 != 0
            let start = at(day: -Double(i / perDay) - 1, hour: 9 + Double(i % perDay) * 2)
            let candidates = (cycling ? bikes : shoes).map(\.id)
            let own = candidates[i % candidates.count]
            let a = ActivityRecord(source: .healthKit, sourceID: "stock-\(i)",
                                   sportType: (cycling ? SportCategory.cycling : .running).defaultSportType,
                                   startAt: start, endAt: start.addingTimeInterval(3_600),
                                   distanceMeters: Double(5_000 + i % 40 * 1_000), durationSeconds: 3_600, sourceName: "Testuhr")
            d.activities.append(a)
            if i < open {
                d.pendings.append(i % 2 == 0
                    ? PendingAssignment(activityID: a.id, state: .suggested, proposedGearIDs: [own],
                                        alternatives: candidates.filter { $0 != own }.map { [$0] },
                                        reason: .history, confidence: .medium, createdAt: start)
                    : PendingAssignment(activityID: a.id, state: .unresolved, candidateGearIDs: candidates,
                                        reason: .multipleCandidates, confidence: .none, createdAt: start))
            } else {
                d.assignments.append(ActivityGearAssignment(activityID: a.id, gearID: own, origin: .manual, createdAt: start))
            }
        }
        d.maintenanceRules = [
            MaintenanceRule(gearID: extras[2].id, kind: .lubricated, metric: .distance, intervalValue: 300_000),
            MaintenanceRule(gearID: shoes[0].id, kind: .inspected, metric: .distance, intervalValue: 600_000),
        ]
        return d
    }

    /// Rennrad mit montierter Kette (seit Tag 0), vier Fahrten, Schmierung an Tag 3, Messung an Tag 9, zwei Regeln an der Kette:
    /// Schmieren alle 100 km (Vorwarnung 20 km) und Messgrenze 0,5. Seit der Schmierung: 35 + 40 + 30 = 105 km → fällig.
    static var maintenance: GearDataset {
        let bike = GearItem(name: "Canyon Endurace", createdAt: at(day: 0), category: .cycling, subtype: .roadBike)
        let chain = GearItem(name: "Kette", createdAt: at(day: 0), category: .cycling)
        var d = GearDataset()
        d.gear = [bike, chain]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
        d.installations = [Installation(parentGearID: bike.id, childGearID: chain.id, startedAt: at(day: 0))]
        for (day, km) in [(2.0, 42.3), (4, 35), (6, 40), (9, 30)] {
            let a = ActivityRecord(source: .manual, sportType: SportCategory.cycling.defaultSportType, startAt: at(day: day),
                                   endAt: at(day: day).addingTimeInterval(5_400), distanceMeters: km * 1_000, durationSeconds: 5_400)
            d.activities.append(a)
            d.assignments.append(ActivityGearAssignment(activityID: a.id, gearID: bike.id, origin: .manual, createdAt: at(day: day)))
        }
        d.maintenanceEvents = [
            MaintenanceEvent(gearID: chain.id, kind: .lubricated, performedAt: at(day: 3)),
            MaintenanceEvent(gearID: chain.id, kind: .wearMeasured, performedAt: at(day: 9), measurement: 0.3),
        ]
        d.maintenanceRules = [
            MaintenanceRule(gearID: chain.id, kind: .lubricated, metric: .distance, intervalValue: 100_000, warningLeadValue: 20_000),
            MaintenanceRule(gearID: chain.id, kind: .wearMeasured, metric: .distance, intervalValue: 0.5),
        ]
        return d
    }

    /// Posteingang (M4): zwei Rennräder, Helm, Radschuhe, Set „Rennrad komplett“, eine abgeschlossene Fahrt auf dem Canyon (Tag 2),
    /// offen: Tag 8 mit Vorschlag Canyon (Gewohnheit), Tag 6 ohne Vorschlag (beide Räder gleich plausibel).
    static var inbox: GearDataset {
        let canyon = GearItem(name: "Canyon Endurace", createdAt: at(day: 0), category: .cycling, subtype: .roadBike)
        let cube = GearItem(name: "Cube Agree", createdAt: at(day: 0), category: .cycling, subtype: .roadBike)
        let helmet = GearItem(name: "Helm", createdAt: at(day: 0), category: .cycling)
        let shoes = GearItem(name: "Radschuhe", createdAt: at(day: 0), category: .cycling)
        let cycling = SportCategory.cycling.defaultSportType
        var d = GearDataset()
        d.gear = [canyon, cube, helmet, shoes]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
        d.presets = [GearPreset(name: "Rennrad komplett", sportTypes: [cycling], memberGearIDs: [canyon.id, helmet.id, shoes.id])]
        func ride(_ source: String, day: Double, km: Double) -> ActivityRecord {
            ActivityRecord(source: .healthKit, sourceID: source, sportType: cycling, startAt: at(day: day),
                           endAt: at(day: day).addingTimeInterval(5_400), distanceMeters: km * 1_000, durationSeconds: 5_400,
                           sourceName: "Testuhr")
        }
        let done = ride("inbox-done", day: 2, km: 42.3), unclear = ride("inbox-unclear", day: 6, km: 28.1), suggested = ride("inbox-suggested", day: 8, km: 35)
        d.activities = [done, unclear, suggested]
        d.assignments = [ActivityGearAssignment(activityID: done.id, gearID: canyon.id, origin: .manual, createdAt: at(day: 2))]
        d.pendings = [
            PendingAssignment(activityID: suggested.id, state: .suggested, proposedGearIDs: [canyon.id], alternatives: [[cube.id]],
                              reason: .history, confidence: .medium, createdAt: at(day: 8)),
            PendingAssignment(activityID: unclear.id, state: .unresolved, candidateGearIDs: [canyon.id, cube.id],
                              reason: .multipleCandidates, confidence: .none, createdAt: at(day: 6)),
        ]
        return d
    }

    /// M6: wie „inbox“, aber nur die Fahrt an Tag 8 mit Vorschlag Canyon ist offen (genau eine Einzelmeldung, keine Sammelmeldung).
    static var inboxOne: GearDataset {
        var d = inbox
        let unclear = Set(d.pendings.filter { $0.state == .unresolved }.map(\.activityID))
        d.activities.removeAll { unclear.contains($0.id) }
        d.pendings.removeAll { unclear.contains($0.activityID) }
        return d
    }

    /// Knapp über einer Seite des Posteingangs: 22 offene Fahrten ohne Vorschlag (31.10. zurück bis 10.10.), zwei Rennräder.
    static var paging: GearDataset {
        let bikes = ["Canyon Endurace", "Cube Agree"].map {
            GearItem(name: $0, createdAt: at(day: -100), category: .cycling, subtype: .roadBike)
        }
        var d = GearDataset()
        d.gear = bikes
        d.statusChanges = bikes.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: -100)) }
        for i in 1...22 {
            let start = at(day: -Double(i))
            let a = ActivityRecord(source: .healthKit, sourceID: "paging-\(i)", sportType: SportCategory.cycling.defaultSportType,
                                   startAt: start, endAt: start.addingTimeInterval(3_600), distanceMeters: 20_000,
                                   durationSeconds: 3_600, sourceName: "Testuhr")
            d.activities.append(a)
            d.pendings.append(PendingAssignment(activityID: a.id, state: .unresolved, candidateGearIDs: bikes.map(\.id),
                                                reason: .multipleCandidates, confidence: .none, createdAt: start))
        }
        return d
    }

    /// Verschachtelt: Rennrad → Laufrad → Reifen (M5-Befund), eine Fahrt auf dem Rennrad.
    static var nested: GearDataset {
        let bike = GearItem(name: "Canyon Endurace", createdAt: at(day: 0), category: .cycling, subtype: .roadBike)
        let wheel = GearItem(name: "Laufrad", createdAt: at(day: 0), category: .cycling)
        let tire = GearItem(name: "Reifen", createdAt: at(day: 0), category: .cycling)
        var d = GearDataset()
        d.gear = [bike, wheel, tire]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
        d.installations = [Installation(parentGearID: bike.id, childGearID: wheel.id, startedAt: at(day: 0)),
                           Installation(parentGearID: wheel.id, childGearID: tire.id, startedAt: at(day: 0))]
        let a = ActivityRecord(source: .manual, sportType: SportCategory.cycling.defaultSportType, startAt: at(day: 2),
                               endAt: at(day: 2).addingTimeInterval(5_400), distanceMeters: 42_300, durationSeconds: 5_400)
        d.activities = [a]
        d.assignments = [ActivityGearAssignment(activityID: a.id, gearID: bike.id, origin: .manual, createdAt: at(day: 2))]
        return d
    }

    /// Verlauf (M9.1): Rennrad mit montierter Kette, Laufschuhe; zwei Fahrten (eine ohne Distanz), ein Lauf,
    /// Kette und Reifen eingebaut, Kette geschmiert, Reifen getauscht, Schuhe gereinigt.
    static var history: GearDataset {
        let bike = GearItem(name: "Canyon Endurace", createdAt: at(day: 0), category: .cycling, subtype: .roadBike)
        let chain = GearItem(name: "Kette", createdAt: at(day: 0), category: .cycling)
        let run = GearItem(name: "Laufschuhe Pegasus", createdAt: at(day: 0), category: .running, subtype: .roadRunning)
        let oldTire = GearItem(name: "Reifen Conti", status: .retired, createdAt: at(day: 0), category: .cycling)
        let newTire = GearItem(name: "Reifen Schwalbe", createdAt: at(day: 6), category: .cycling)
        var d = GearDataset()
        d.gear = [bike, chain, run, oldTire, newTire]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
            + [GearStatusChange(gearID: oldTire.id, status: .retired, effectiveAt: at(day: 6))]
        d.installations = [
            Installation(parentGearID: bike.id, childGearID: chain.id, startedAt: at(day: 0)),
            Installation(parentGearID: bike.id, childGearID: oldTire.id, startedAt: at(day: 0), endedAt: at(day: 6)),
            Installation(parentGearID: bike.id, childGearID: newTire.id, startedAt: at(day: 6)),
        ]
        func activity(_ category: SportCategory, day: Double, minutes: Double, km: Double?, gear: GearItem) {
            let a = ActivityRecord(source: .manual, sportType: category.defaultSportType, startAt: at(day: day),
                                   endAt: at(day: day).addingTimeInterval(minutes * 60),
                                   distanceMeters: km.map { $0 * 1_000 }, durationSeconds: minutes * 60)
            d.activities.append(a)
            d.assignments.append(ActivityGearAssignment(activityID: a.id, gearID: gear.id, origin: .manual, createdAt: at(day: day)))
        }
        activity(.cycling, day: 2, minutes: 95, km: 42.3, gear: bike)
        activity(.running, day: 4, minutes: 40, km: 7.5, gear: run)
        activity(.cycling, day: 8, minutes: 60, km: nil, gear: bike)
        d.maintenanceEvents = [
            // Je Montage genau ein Ereignis, wie `ComponentPlanner` es schreibt (Kette und Reifen zum selben Zeitpunkt).
            MaintenanceEvent(gearID: bike.id, kind: .partInstalled, performedAt: at(day: 0)),
            MaintenanceEvent(gearID: bike.id, kind: .partInstalled, performedAt: at(day: 0)),
            MaintenanceEvent(gearID: chain.id, kind: .lubricated, performedAt: at(day: 3)),
            MaintenanceEvent(gearID: bike.id, kind: .partReplaced, performedAt: at(day: 6)),
            MaintenanceEvent(gearID: run.id, kind: .cleaned, performedAt: at(day: 9)),
        ]
        return d
    }

    /// Kosten (M9.2): Rennrad 1.299 € + 45 € Wartung mit 100 km (13,44 €/km), montierte Kette ohne Kaufpreis (20 € Wartung),
    /// Laufschuhe 150 € mit 7,5 km, Radschuhe 80 € mit einer Fahrt ohne und einer mit 20 km (Distanz unvollständig, keine Kosten/km), Helm ganz ohne Kosten.
    static var costs: GearDataset {
        let bike = GearItem(name: "Canyon Endurace", createdAt: at(day: 0), category: .cycling, subtype: .roadBike, purchasePriceMinor: 129_900)
        let chain = GearItem(name: "Kette", createdAt: at(day: 0), category: .cycling)
        let run = GearItem(name: "Laufschuhe Pegasus", createdAt: at(day: 0), category: .running, subtype: .roadRunning, purchasePriceMinor: 15_000)
        let shoes = GearItem(name: "Radschuhe", createdAt: at(day: 0), category: .cycling, purchasePriceMinor: 8_000)
        let helmet = GearItem(name: "Helm", createdAt: at(day: 0), category: .cycling)
        var d = GearDataset()
        d.gear = [bike, chain, run, shoes, helmet]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
        d.installations = [Installation(parentGearID: bike.id, childGearID: chain.id, startedAt: at(day: 0))]
        func activity(_ category: SportCategory, day: Double, minutes: Double, km: Double?, gear: [GearItem]) {
            let a = ActivityRecord(source: .manual, sportType: category.defaultSportType, startAt: at(day: day),
                                   endAt: at(day: day).addingTimeInterval(minutes * 60),
                                   distanceMeters: km.map { $0 * 1_000 }, durationSeconds: minutes * 60)
            d.activities.append(a)
            d.assignments += gear.map { ActivityGearAssignment(activityID: a.id, gearID: $0.id, origin: .manual, createdAt: at(day: day)) }
        }
        activity(.cycling, day: 2, minutes: 95, km: 42.3, gear: [bike])
        activity(.cycling, day: 4, minutes: 120, km: 57.7, gear: [bike])
        activity(.running, day: 5, minutes: 40, km: 7.5, gear: [run])
        activity(.cycling, day: 6, minutes: 50, km: nil, gear: [shoes])
        activity(.cycling, day: 7, minutes: 30, km: 20, gear: [shoes])
        d.maintenanceEvents = [
            MaintenanceEvent(gearID: bike.id, kind: .repaired, performedAt: at(day: 3), costMinor: 4_500),
            MaintenanceEvent(gearID: chain.id, kind: .lubricated, performedAt: at(day: 3), costMinor: 2_000),
            MaintenanceEvent(gearID: helmet.id, kind: .inspected, performedAt: at(day: 3)),
        ]
        return d
    }

    static var basic: GearDataset {
        let bike = GearItem(name: "Canyon Endurace", status: .active, createdAt: at(day: 0), category: .cycling, subtype: .roadBike)
        let shoes = GearItem(name: "Radschuhe", createdAt: at(day: 0), category: .cycling)
        let run = GearItem(name: "Laufschuhe Pegasus", createdAt: at(day: 0), category: .running, subtype: .roadRunning)
        let racket = GearItem(name: "Tennisschläger", createdAt: at(day: 0), category: .racketSports, subtype: .tennis)
        let old = GearItem(name: "Alte Laufschuhe", status: .archived, createdAt: at(day: 0), category: .running)
        var d = GearDataset()
        d.gear = [bike, shoes, run, racket, old]
        d.statusChanges = d.gear.map { GearStatusChange(gearID: $0.id, status: .active, effectiveAt: at(day: 0)) }
            + [GearStatusChange(gearID: old.id, status: .archived, effectiveAt: at(day: 5))]
        func activity(_ category: SportCategory, day: Double, minutes: Double, km: Double?, gear: [GearItem]) {
            let a = ActivityRecord(source: .manual, sportType: category.defaultSportType, startAt: at(day: day),
                                   endAt: at(day: day).addingTimeInterval(minutes * 60),
                                   distanceMeters: km.map { $0 * 1_000 }, durationSeconds: minutes * 60)
            d.activities.append(a)
            d.assignments += gear.map { ActivityGearAssignment(activityID: a.id, gearID: $0.id, origin: .manual, createdAt: at(day: day)) }
        }
        activity(.cycling, day: 2, minutes: 95, km: 42.3, gear: [bike, shoes])
        activity(.running, day: 4, minutes: 40, km: 7.5, gear: [run])
        activity(.cycling, day: 8, minutes: 60, km: nil, gear: [bike])
        activity(.racketSports, day: 10, minutes: 75, km: nil, gear: [racket])
        return d
    }
}
#endif
