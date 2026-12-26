import GearCore
import SwiftData
import SwiftUI

/// Ausrüstungsdetail (SPEC S04): Nutzung, Wartung (Schnellaktionen, Regeln, Status), Komponenten samt früherer, Verlauf.
struct GearDetailView: View {
    let gearID: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Query private var rows: [GearEntity]
    @Query private var summaries: [GearUsageSummaryEntity]
    /// Thousands of ledger entries are read off the main thread (M9.3); `nil` until the first read is done.
    @State private var ledger: GearLedger?
    @State private var showRename = false
    @State private var newName = ""
    @State private var showPrice = false
    @State private var priceText = ""
    @Query private var maintenanceEvents: [MaintenanceEventEntity]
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
            }
        }
        .stockValue($ledger, key: gearID) { [gearID] in try GearLedger.load($0, gearID: gearID) }
        .navigationTitle(rows.first?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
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
        return List {
            Section {
                HStack(spacing: 12) {
                    SymbolBadge(systemName: DisplayNames.symbol(for: category))
                    VStack(alignment: .leading) {
                        Text(gear.name).font(.title2.bold()).accessibilityIdentifier("detailName")
                        Text(gear.subtypeRaw.flatMap(SportSubtype.init(rawValue:)).map(DisplayNames.name(for:)) ?? DisplayNames.name(for: category))
                            .foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Status", value: DisplayNames.name(for: status)).accessibilityIdentifier("detailStatus")
                if mounted.first != nil {
                    // Nur Text, kein Link zurück: Teil und Elternteil würden sich beim Aufbau endlos gegenseitig auswerten.
                    LabeledContent("Verbaut in", value: installedInPath).accessibilityIdentifier("installedIn")
                    // Eine Komponente tauscht, baut um oder aus an ihrer eigenen Seite (SPEC 4.3, 4.4).
                    Button("Ersetzen", systemImage: "arrow.triangle.2.circlepath") { componentSheet = .replace(gearID) }
                        .accessibilityIdentifier("componentReplace.\(gear.name)")
                    Button("Umbauen", systemImage: "arrow.left.arrow.right") { componentSheet = .move(gearID) }
                        .accessibilityIdentifier("componentMove.\(gear.name)")
                    Button("Ausbauen", systemImage: "minus.circle") { componentSheet = .unmount(gearID) }
                        .accessibilityIdentifier("componentUnmount.\(gear.name)")
                }
            }
            Section("Nutzung") {
                LabeledContent("Nutzungen", value: usage.uses.formatted()).accessibilityIdentifier("usageUses")
                LabeledContent("Distanz", value: DisplayNames.distance(usage.distanceMeters)).accessibilityIdentifier("usageDistance")
                LabeledContent("Dauer", value: DisplayNames.duration(usage.durationSeconds))
                if case let .value(since) = UsageQuery(entries: ledger.entries, installations: allInstallations.map(\.value)).sinceInstallation(of: gearID) {
                    LabeledContent("Seit Einbau", value: since.uses == 1 ? "1 Nutzung" : "\(since.uses.formatted()) Nutzungen")
                        .accessibilityIdentifier("sinceInstallation")
                }
            }
            costSection(gear, usage: usage)
            ComponentsSection(gearID: gearID, isArchived: status == .archived, sheet: $componentSheet)
            MaintenanceSection(gearID: gearID, isArchived: status == .archived, entries: ledger.entries,
                               components: childInstallations.compactMap { c in allGear.first { $0.id == c.childGearID }.map { (id: $0.id, name: $0.name) } },
                               componentSheet: $componentSheet, form: $maintenanceForm, ruleSheet: $ruleSheet, partDialog: $partDialog)
            Section("Aktionen") {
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
                statusActions(gear, status)
                Button("Löschen", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    .accessibilityIdentifier("detailDelete")
                    .confirmationDialog("„\(gear.name)“ löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
                        Button("Endgültig löschen", role: .destructive) {
                            Task { if await model.deleteGear(gearID) { dismiss() } }
                        }
                        .accessibilityIdentifier("confirmDeleteGear")
                        Button("Abbrechen", role: .cancel) {}
                    } message: {
                        Text("Die Ausrüstung wird mit Montagen, Wartungen und Zuordnungen endgültig gelöscht. Die Aktivitäten bleiben erhalten. Willst du sie nur ausblenden, archiviere sie.")
                    }
            }
            if !ledger.history.isEmpty {
                GearHistorySection(activityIDs: ledger.history)
            }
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
        .sheet(item: $maintenanceForm) { MaintenanceFormView(gearID: gearID, kind: $0.kind) }
        .sheet(item: $ruleSheet) { RuleFormView(gearID: gearID, editing: $0.rule) }
        .confirmationDialog("Teil wechseln", isPresented: $partDialog, titleVisibility: .visible) {
            Button("Teil einbauen") { componentSheet = .add }
            ForEach(childInstallations.compactMap { c in allGear.first { $0.id == c.childGearID } }, id: \.id) { c in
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

    /// Kosten dieses Gegenstands samt seiner Teile (SPEC 8.5); ohne jeden Betrag keine Zeile, der Weg zum Kaufpreis steht bei den Aktionen.
    @ViewBuilder
    private func costSection(_ gear: GearEntity, usage: UsageSummary) -> some View {
        let result = CostSummary.run(gear: allGear.map(\.value), maintenance: maintenanceEvents.map(\.value),
                                     installations: allInstallations.map(\.value), distances: [gearID: usage.distanceMeters])
        if let row = result.row(for: gearID) {
            Section("Kosten") {
                LabeledContent(row.componentsMinor == nil ? "Gesamt" : "Gesamt mit Teilen", value: CostText.money(row.grandTotalMinor))
                    .accessibilityIdentifier("detailCostTotal")
                if let p = row.purchaseMinor {
                    LabeledContent("Kaufpreis", value: CostText.money(p)).accessibilityIdentifier("detailPurchaseValue")
                }
                if let m = row.maintenanceMinor { LabeledContent("Wartung", value: CostText.money(m)) }
                if let c = row.componentsMinor {
                    LabeledContent("Teile", value: CostText.money(c)).accessibilityIdentifier("detailCostParts")
                }
                LabeledContent("Kosten pro km", value: CostText.perKilometerValue(row.perKilometer))
                    .accessibilityIdentifier("detailCostPerKm")
                if row.isPurchasePriceMissing {
                    Text("Ohne Kaufpreis gerechnet.").font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private func statusActions(_ gear: GearEntity, _ status: GearStatus) -> some View {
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

/// The activities of one gear, newest first. A bike can have thousands, so they are loaded page by page.
private struct GearHistorySection: View {
    let activityIDs: [UUID]
    @State private var limit = Self.page
    private static let page = 30

    var body: some View {
        Section("Verlauf") {
            GearHistoryRows(ids: Array(activityIDs.prefix(limit)))
            if activityIDs.count > limit {
                ProgressView().frame(maxWidth: .infinity, minHeight: 44)
                    .onAppear { limit += Self.page }
                    .id(limit)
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
        ForEach(activities, id: \.id) { ActivityRow(activity: $0.value) }
    }
}

/// The ledger of one item as values, with its activities newest first.
struct GearLedger: Sendable {
    var entries: [UsageLedgerEntry]
    var history: [UUID]

    static func load(_ context: ModelContext, gearID: UUID) throws -> GearLedger {
        let entries = try context.fetch(FetchDescriptor<LedgerEntryEntity>(predicate: #Predicate { $0.gearID == gearID }))
            .map(\.value)
        var latest: [UUID: Date] = [:]
        for entry in entries { latest[entry.key.activityID] = entry.occurredAt }
        let history = latest.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map(\.key)
        return GearLedger(entries: entries, history: history)
    }
}
