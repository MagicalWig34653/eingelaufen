import GearCore
import SwiftData
import SwiftUI

/// Gear page (SPEC S04) in the track design: picture, standing on the own limit, parts, maintenance, rides.
/// The rarer actions sit in the "Mehr" menu.
struct GearDetailView: View {
    let gearID: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var rows: [GearEntity]
    @Query private var summaries: [GearUsageSummaryEntity]
    /// Thousands of ledger entries are read off the main thread (M9.3); `nil` until the first read is done.
    @State private var ledger: GearLedger?
    @State private var showRename = false
    @State private var newName = ""
    @State private var showPrice = false
    @State private var priceText = ""
    @Query private var maintenanceEvents: [MaintenanceEventEntity]
    @Query private var rules: [MaintenanceRuleEntity]
    @State private var confirmArchive = false
    @State private var confirmDelete = false
    @State private var showAddActivity = false
    @State private var componentSheet: ComponentSheet?
    @State private var maintenanceForm: MaintenanceFormKind?
    @State private var ruleSheet: RuleSheet?
    @State private var partDialog = false
    @Query private var mounted: [InstallationEntity]
    @Query private var childInstallations: [InstallationEntity]
    @Query private var allInstallations: [InstallationEntity]
    @Query private var allGear: [GearEntity]

    init(gearID: UUID) {
        self.gearID = gearID
        _rows = Query(filter: #Predicate { $0.id == gearID })
        _summaries = Query(filter: #Predicate { $0.gearID == gearID })
        _mounted = Query(filter: #Predicate { $0.childGearID == gearID && $0.endedAt == nil })
        _childInstallations = Query(filter: #Predicate { $0.parentGearID == gearID && $0.endedAt == nil })
    }

    var body: some View {
        Group {
            if let gear = rows.first {
                if let ledger { content(gear, ledger) } else { StockPlaceholder() }
            } else {
                ContentUnavailableView("Nicht gefunden", systemImage: "questionmark.folder")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .stockValue($ledger, key: gearID) { [gearID] in try GearLedger.load($0, gearID: gearID) }
    }

    /// „Fahrrad › Laufrad“: Weg bis zur obersten Ausrüstung (verschachtelte Komponenten), oberste zuerst.
    private var installedInPath: String {
        let ids = InstallationGraph(allInstallations.map(\.value)).ancestors(of: gearID, at: Date())
        let names = Dictionary(allGear.map { ($0.id, $0.name) }, uniquingKeysWith: { a, _ in a })
        return DisplayNames.installedIn(path: ids.reversed().compactMap { names[$0] })
    }

    private func content(_ gear: GearEntity, _ ledger: GearLedger) -> some View {
        let status = GearStatus(rawValue: gear.statusRaw) ?? .active
        let category = SportCategory(rawValue: gear.categoryRaw) ?? .other
        let usage = summaries.first?.value ?? UsageSummary(uses: 0, distanceMeters: .noData, durationSeconds: .noData)
        let isMounted = mounted.first != nil
        let partIDs = childInstallations.map(\.childGearID)
        let isBike = !partIDs.isEmpty || (category == .cycling && gear.subtypeRaw != nil && !isMounted)
        let reports = MaintenanceReports.build(gear: allGear, rules: rules, events: maintenanceEvents,
                                               entries: ledger.entries + ledger.partEntries, installations: allInstallations,
                                               now: Date(), only: Set(partIDs + [gearID]))
        let standings = Dictionary(reports.compactMap(\.standing).map { ($0.gearID, $0) }, uniquingKeysWith: { a, _ in a })
        let standing = standings[gearID]
        let art = GearArt(gear, isComponent: isMounted, standing: standing,
                          parts: allGear.filter { partIDs.contains($0.id) }, standings: standings)
        let hasRules = rules.contains { $0.gearID == gearID }
        let components = childInstallations.compactMap { c in allGear.first { $0.id == c.childGearID }.map { (id: $0.id, name: $0.name) } }

        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                header(gear, category: category, usage: usage, isBike: isBike)
                GearPicture(kind: art.kind, category: category, ratio: art.ratio, side: 220, name: gear.name)
                    .frame(maxWidth: .infinity)
                if isMounted { mountedCard(gear) }
                // A bike with parts shows its parts instead, unless it has a limit of its own.
                if !isBike || hasRules || partIDs.isEmpty { standingBlock(standing, category: category, hasRules: hasRules, archived: status == .archived) }
                if isBike {
                    ComponentsSection(gearID: gearID, isArchived: status == .archived, sheet: $componentSheet)
                }
                MaintenanceSection(gearID: gearID, isArchived: status == .archived, entries: ledger.entries,
                                   offersFirstRule: hasRules || isBike && !partIDs.isEmpty,
                                   components: components, componentSheet: $componentSheet, form: $maintenanceForm,
                                   ruleSheet: $ruleSheet, partDialog: $partDialog)
                if !ledger.history.isEmpty {
                    GearHistorySection(activityIDs: ledger.history)
                }
                PageSectionTitle("Nutzung")
                Card {
                    InfoRow(label: "Status", value: DisplayNames.name(for: status)).accessibilityIdentifier("detailStatus")
                    Divider()
                    InfoRow(label: "Nutzungen", value: "\(usage.uses)").accessibilityIdentifier("usageUses")
                    Divider()
                    InfoRow(label: "Distanz", value: DisplayNames.distance(usage.distanceMeters)).accessibilityIdentifier("usageDistance")
                    Divider()
                    InfoRow(label: "Dauer", value: DisplayNames.duration(usage.durationSeconds))
                    if case let .value(since) = UsageQuery(entries: ledger.entries, installations: allInstallations.map(\.value)).sinceInstallation(of: gearID) {
                        Divider()
                        InfoRow(label: "Seit Einbau", value: since.uses == 1 ? "1 Nutzung" : "\(since.uses) Nutzungen")
                            .accessibilityIdentifier("sinceInstallation")
                    }
                }
                costSection(gear, usage: usage)
                if !isBike {
                    ComponentsSection(gearID: gearID, isArchived: status == .archived, sheet: $componentSheet)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .trackPage(title: gear.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { moreMenu(gear, status: status, isMounted: isMounted) }
        }
        .confirmationDialog("„\(gear.name)“ löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Endgültig löschen", role: .destructive) {
                Task { if await model.deleteGear(gearID) { dismiss() } }
            }
            .accessibilityIdentifier("confirmDeleteGear")
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die Ausrüstung wird mit Montagen, Wartungen und Zuordnungen endgültig gelöscht. Die Aktivitäten bleiben erhalten. Willst du sie nur ausblenden, archiviere sie.")
        }
        .alert("Umbenennen", isPresented: $showRename) {
            TextField("Name", text: $newName)
            Button("Speichern") { Task { await model.run(.renameGear(id: gearID, name: newName)) } }
            Button("Abbrechen", role: .cancel) {}
        }
        .alert("Kaufpreis", isPresented: $showPrice) {
            TextField("Betrag in € (leer = nicht erfasst)", text: $priceText).keyboardType(.decimalPad)
            Button("Speichern") {
                if let minor = CostText.parseAmount(priceText) {
                    Task { await model.run(.setPurchasePrice(id: gearID, minor: minor)) }
                } else {
                    model.errorMessage = CostText.invalidAmount
                }
            }
            Button("Abbrechen", role: .cancel) {}
        }
        .confirmationDialog("„\(gear.name)“ archivieren?", isPresented: $confirmArchive, titleVisibility: .visible) {
            Button("Archivieren", role: .destructive) {
                Task { if await model.run(.setGearStatus(id: gearID, status: .archived, effectiveAt: Date())) != nil { dismiss() } }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die Ausrüstung wird ausgeblendet, nicht gelöscht. Ihr Verlauf bleibt erhalten.")
        }
        .sheet(isPresented: $showAddActivity) { ManualActivityView(preselectedGearID: gearID) }
        .sheet(item: $maintenanceForm) { form in
            if form.kind == .inspected { InspectionSheet(gearID: gearID) } else { MaintenanceFormView(gearID: gearID, kind: form.kind) }
        }
        .sheet(item: $ruleSheet) { RuleFormView(gearID: gearID, editing: $0.rule) }
        .confirmationDialog("Teil wechseln", isPresented: $partDialog, titleVisibility: .visible) {
            Button("Teil einbauen") { componentSheet = .add }
            ForEach(components, id: \.id) { c in
                Button("„\(c.name)“ ersetzen") { componentSheet = .replace(c.id) }
            }
        }
        .sheet(item: $componentSheet) { sheet in
            switch sheet {
            case .add: AddComponentSheet(parentID: gearID)
            case .replace(let id): ComponentActionSheet(mode: .replace, componentID: id)
            case .move(let id): ComponentActionSheet(mode: .move, componentID: id)
            case .unmount(let id): ComponentActionSheet(mode: .unmount, componentID: id)
            }
        }
    }

    private func header(_ gear: GearEntity, category: SportCategory, usage: UsageSummary, isBike: Bool) -> some View {
        let kind = gear.subtypeRaw.flatMap(SportSubtype.init(rawValue:)).map(DisplayNames.name(for:)) ?? DisplayNames.name(for: category)
        let distance: String? = if isBike, case .noData = usage.distanceMeters { nil } else if isBike { String(localized: "\(DisplayNames.distance(usage.distanceMeters)) gefahren") } else { nil }
        return VStack(alignment: .leading, spacing: 4) {
            Text(gear.name)
                .displayFont(31, relativeTo: .largeTitle, maximum: 36)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("detailName")
            Text([kind, distance].compactMap { $0 }.joined(separator: " · ")).foregroundStyle(Theme.muted)
        }
    }

    /// Where the part is mounted, with the replacement as the main thing to do with a part (SPEC 4.3, 4.4).
    private func mountedCard(_ gear: GearEntity) -> some View {
        VStack(spacing: 10) {
            // Text only, no link back: part and parent would keep evaluating each other while being built.
            Card { InfoRow(label: "Verbaut in", value: installedInPath).accessibilityIdentifier("installedIn") }
            Button("Teil wechseln") { componentSheet = .replace(gearID) }
                .buttonStyle(PillButtonStyle(filled: false))
                .accessibilityIdentifier("componentReplace.\(gear.name)")
        }
    }

    /// One lap is the own limit. Without one (or without usable data) nothing is claimed.
    @ViewBuilder
    private func standingBlock(_ standing: LimitStanding?, category: SportCategory, hasRules: Bool, archived: Bool) -> some View {
        if let standing {
            let urgent = standing.state >= .dueSoon
            let status = LimitTexts.status(standing)
            var value: String?, limit: String?
            if case let .interval(i) = standing.source {
                value = i.total.map { LimitTexts.amount($0, i.rule.metric) }
                let amount = LimitTexts.amount(i.target, i.rule.metric)
                limit = i.rule.kind == .lubricated ? String(localized: "Schmieren alle \(amount)") : String(localized: "Prüfen bei \(amount)")
            }
            return AnyView(VStack(alignment: .leading, spacing: 8) {
                if let value {
                    Text(value).displayFont(38, relativeTo: .largeTitle, maximum: 56)
                    if let limit { Text(limit).font(.subheadline).foregroundStyle(Theme.muted) }
                }
                TrackLane(ratio: standing.ratio, state: standing.state, height: 30)
                Text(status)
                    .font(.body.weight(urgent ? .semibold : .regular))
                    .foregroundStyle(urgent ? Theme.errorText : Theme.muted)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel([value, limit, status].compactMap { $0 }.joined(separator: ", "))
            .accessibilityIdentifier("detailStanding"))
        } else {
            return AnyView(VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Nicht beurteilbar").font(.body.weight(.semibold))
                    Text(hasRules
                         ? String(localized: "Für deine Grenze fehlen noch Daten.")
                         : String(localized: "Ohne Grenze können wir nichts sagen. \(LimitTexts.missingLimitQuestion(category))"))
                        .foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("detailStanding")
                if !hasRules {
                    Button("Grenze festlegen") { ruleSheet = .new }
                        .buttonStyle(PillButtonStyle(filled: true))
                        .disabled(archived)
                        .accessibilityIdentifier("ruleAdd")
                }
            })
        }
    }

    private func moreMenu(_ gear: GearEntity, status: GearStatus, isMounted: Bool) -> some View {
        Menu {
            Button("Aktivität eintragen", systemImage: "plus.circle") { showAddActivity = true }
                .disabled(status == .archived)
                .accessibilityIdentifier("detailAddActivity")
            Button("Umbenennen", systemImage: "pencil") { newName = gear.name; showRename = true }
                .accessibilityIdentifier("detailRename")
            Button("Kaufpreis", systemImage: "eurosign.circle") {
                priceText = gear.purchasePriceMinor.map { CostText.plainAmount($0) } ?? ""
                showPrice = true
            }
            .accessibilityIdentifier("detailPurchasePrice")
            if isMounted {
                Button("Umbauen", systemImage: "arrow.left.arrow.right") { componentSheet = .move(gearID) }
                    .accessibilityIdentifier("componentMove.\(gear.name)")
                Button("Ausbauen", systemImage: "minus.circle") { componentSheet = .unmount(gearID) }
                    .accessibilityIdentifier("componentUnmount.\(gear.name)")
            }
            statusActions(status)
            Button("Löschen", systemImage: "trash", role: .destructive) { confirmDelete = true }
                .accessibilityIdentifier("detailDelete")
        } label: { Image(systemName: "line.3.horizontal") }
            .accessibilityLabel("Mehr")
            .accessibilityIdentifier("detailMore")
    }

    /// Kosten dieses Gegenstands samt seiner Teile (SPEC 8.5); ohne jeden Betrag keine Zeile, der Weg zum Kaufpreis steht unter „Mehr“.
    @ViewBuilder
    private func costSection(_ gear: GearEntity, usage: UsageSummary) -> some View {
        let result = CostSummary.run(gear: allGear.map(\.value), maintenance: maintenanceEvents.map(\.value),
                                     installations: allInstallations.map(\.value), distances: [gearID: usage.distanceMeters])
        if let row = result.row(for: gearID) {
            PageSectionTitle("Kosten")
            Card {
                InfoRow(label: row.componentsMinor == nil ? "Gesamt" : "Gesamt mit Teilen", value: CostText.money(row.grandTotalMinor))
                    .accessibilityIdentifier("detailCostTotal")
                if let p = row.purchaseMinor {
                    Divider()
                    InfoRow(label: "Kaufpreis", value: CostText.money(p)).accessibilityIdentifier("detailPurchaseValue")
                }
                if let m = row.maintenanceMinor { Divider(); InfoRow(label: "Wartung", value: CostText.money(m)) }
                if let c = row.componentsMinor {
                    Divider()
                    InfoRow(label: "Teile", value: CostText.money(c)).accessibilityIdentifier("detailCostParts")
                }
                Divider()
                InfoRow(label: "Kosten pro km", value: CostText.perKilometerValue(row.perKilometer))
                    .accessibilityIdentifier("detailCostPerKm")
                if row.isPurchasePriceMissing {
                    Text("Ohne Kaufpreis gerechnet.").font(.footnote).foregroundStyle(Theme.muted).padding(.bottom, 10)
                }
            }
        }
    }

    @ViewBuilder
    private func statusActions(_ status: GearStatus) -> some View {
        switch status {
        case .archived:
            Button("Wiederherstellen", systemImage: "arrow.uturn.backward") { set(.active) }.accessibilityIdentifier("detailRestore")
        case .stored:
            Button("Wieder aktivieren", systemImage: "arrow.uturn.backward") { set(.active) }.accessibilityIdentifier("detailActivate")
            Button("Archivieren", systemImage: "archivebox", role: .destructive) { confirmArchive = true }.accessibilityIdentifier("detailArchive")
        default:
            Button("Einlagern", systemImage: "shippingbox") { set(.stored) }.accessibilityIdentifier("detailStore")
            Button("Archivieren", systemImage: "archivebox", role: .destructive) { confirmArchive = true }.accessibilityIdentifier("detailArchive")
        }
    }

    private func set(_ status: GearStatus) {
        Task { await model.run(.setGearStatus(id: gearID, status: status, effectiveAt: Date())) }
    }
}

/// The rides of one item, a page at a time: thousands of them would hold up the screen (M9.3).
private struct GearHistorySection: View {
    let activityIDs: [UUID]
    @State private var limit = Self.page
    private static let page = 30

    var body: some View {
        PageSectionTitle("Zuletzt unterwegs")
        Card {
            LazyVStack(alignment: .leading, spacing: 0) {
                GearHistoryRows(ids: Array(activityIDs.prefix(limit)))
                if activityIDs.count > limit {
                    ProgressView().frame(maxWidth: .infinity, minHeight: 44)
                        .onAppear { limit += Self.page }
                        .id(limit)
                }
            }
        }
    }
}

private struct GearHistoryRows: View {
    @Query private var activities: [ActivityEntity]

    init(ids: [UUID]) {
        _activities = Query(filter: #Predicate<ActivityEntity> { ids.contains($0.id) },
                            sort: \.startAt, order: .reverse)
    }

    var body: some View {
        ForEach(activities, id: \.id) { a in
            ActivityRow(activity: a.value).padding(.vertical, 8)
            if a.id != activities.last?.id { Divider() }
        }
    }
}

/// The ledger of one item and of its mounted parts as values, with the item's activities newest first.
struct GearLedger: Sendable {
    var entries: [UsageLedgerEntry]
    /// The parts' own entries are needed for their standing.
    var partEntries: [UsageLedgerEntry]
    var history: [UUID]

    static func load(_ context: ModelContext, gearID: UUID) throws -> GearLedger {
        let entries = try context.fetch(FetchDescriptor<LedgerEntryEntity>(predicate: #Predicate { $0.gearID == gearID }))
            .map(\.value)
        let partIDs = try context.fetch(FetchDescriptor<InstallationEntity>(
            predicate: #Predicate { $0.parentGearID == gearID && $0.endedAt == nil })).map(\.childGearID)
        let partEntries = partIDs.isEmpty ? [] : try context.fetch(FetchDescriptor<LedgerEntryEntity>(
            predicate: #Predicate { partIDs.contains($0.gearID) })).map(\.value)
        var latest: [UUID: Date] = [:]
        for entry in entries { latest[entry.key.activityID] = entry.occurredAt }
        let history = latest.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map(\.key)
        return GearLedger(entries: entries, partEntries: partEntries, history: history)
    }
}
