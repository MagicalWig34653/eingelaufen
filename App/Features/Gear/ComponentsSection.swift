import GearCore
import SwiftData
import SwiftUI

/// Wertbasierte Navigation zu einem Gegenstand. Das Ziel wird nur beim Öffnen gebaut; ein Closure-Ziel würde im Detail
/// bei jeder Auswertung ein weiteres `GearDetailView` samt Abfragen anlegen (Endlosschleife, per `sample` belegt).
struct GearRoute: Hashable { var id: UUID }

/// Welches Blatt für Komponenten gerade offen ist (gehört dem Ausrüstungsdetail, damit Wartung und Komponenten es teilen).
enum ComponentSheet: Identifiable, Hashable {
    case add
    case replace(UUID), move(UUID), unmount(UUID)
    var id: String {
        switch self {
        case .add: "add"
        case .replace(let id): "replace.\(id)"
        case .move(let id): "move.\(id)"
        case .unmount(let id): "unmount.\(id)"
        }
    }
}

/// Parts of a gear (SPEC S04, 4.3, 4.4): current ones as tiles with their standing, earlier ones stay reachable.
struct ComponentsSection: View {
    let gearID: UUID
    let isArchived: Bool
    @Binding var sheet: ComponentSheet?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var installations: [InstallationEntity]
    @Query private var allInstallations: [InstallationEntity]
    @Query private var allGear: [GearEntity]
    @Query private var rules: [MaintenanceRuleEntity]
    @Query private var events: [MaintenanceEventEntity]
    @Query private var ledger: [LedgerEntryEntity]

    init(gearID: UUID, isArchived: Bool, sheet: Binding<ComponentSheet?>) {
        self.gearID = gearID
        self.isArchived = isArchived
        _sheet = sheet
        _installations = Query(filter: #Predicate { $0.parentGearID == gearID })
    }

    private var entries: [ComponentHistoryEntry] { ComponentHistory.entries(parent: gearID, installations: installations.map(\.value)) }

    var body: some View {
        let current = entries.filter(\.isCurrent), previous = entries.filter { !$0.isCurrent }
        let byID = Dictionary(allGear.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let reports = MaintenanceReports.build(gear: allGear, rules: rules, events: events, ledger: ledger,
                                               installations: allInstallations, now: Date())
        let standings = Dictionary(reports.compactMap(\.standing).map { ($0.gearID, $0) }, uniquingKeysWith: { a, _ in a })
        // Most urgent first; what cannot be judged comes last.
        let sorted = current.sorted {
            let a = standings[$0.childID], b = standings[$1.childID]
            return (a?.state ?? .unknown, a?.ratio ?? -1) > (b?.state ?? .unknown, b?.ratio ?? -1)
        }
        VStack(alignment: .leading, spacing: 10) {
            PageSectionTitle("Teile")
            if current.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Noch keine Teile").font(.body.weight(.semibold))
                        Text("Das ist in Ordnung, alles ist optional.").font(.subheadline).foregroundStyle(Theme.muted)
                    }
                    .padding(.vertical, 12)
                }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top),
                                         count: typeSize.isAccessibilitySize ? 1 : 3), spacing: 8) {
                    ForEach(sorted, id: \.installationID) { entry in
                        tile(entry, gear: byID[entry.childID], standing: standings[entry.childID])
                    }
                }
            }
            Button("Teil hinzufügen") { sheet = .add }
                .buttonStyle(PillButtonStyle(filled: false))
                .disabled(isArchived)
                .accessibilityIdentifier("componentAdd")
            if !previous.isEmpty {
                PageSectionTitle("Frühere Teile")
                Card {
                    ForEach(previous, id: \.installationID) { entry in
                        let childName = byID[entry.childID]?.name ?? String(localized: "Unbekannt")
                        if entry.installationID != previous.first?.installationID { Divider() }
                        NavigationLink(value: GearRoute(id: entry.childID)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(childName).font(.body.weight(.semibold))
                                    Text("\(DisplayNames.day(entry.startedAt)) bis \(DisplayNames.day(entry.endedAt ?? entry.startedAt))")
                                        .font(.footnote).foregroundStyle(Theme.muted)
                                }
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.muted).accessibilityHidden(true)
                            }
                            .multilineTextAlignment(.leading)
                            .frame(minHeight: 54)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("previousComponent.\(childName)")
                    }
                }
            }
        }
    }

    private func tile(_ entry: ComponentHistoryEntry, gear: GearEntity?, standing: LimitStanding?) -> some View {
        let name = gear?.name ?? String(localized: "Unbekannt")
        let category = gear.flatMap { SportCategory(rawValue: $0.categoryRaw) } ?? .other
        let line = LimitTexts.short(standing)
        let urgent = (standing?.state ?? .unknown) >= .dueSoon
        let since = String(localized: "seit \(DisplayNames.day(entry.startedAt))")
        return NavigationLink(value: GearRoute(id: entry.childID)) {
            VStack(alignment: .leading, spacing: 3) {
                GearPicture(kind: gear.flatMap { ReliefKind.of($0, isComponent: true) }, category: category,
                            ratio: standing?.ratio, side: 72, name: name)
                    .frame(maxWidth: .infinity)
                Text(name).font(.subheadline.weight(.semibold))
                if let standing { TrackLane(ratio: standing.ratio, state: standing.state, height: 12) }
                Text(line)
                    .font(.footnote.weight(urgent ? .semibold : .regular))
                    .foregroundStyle(urgent ? Theme.errorText : Theme.muted)
            }
            .multilineTextAlignment(.leading)
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 19))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel([name, standing.map(LimitTexts.status) ?? line, since].joined(separator: ", "))
        .accessibilityIdentifier("component.\(name)")
    }
}

/// Neue Komponente aus Starter-Vorlage oder frei (SPEC S04): nur der Name ist Pflicht.
struct AddComponentSheet: View {
    let parentID: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Query private var parents: [GearEntity]
    @State private var name = ""
    @State private var selected: String?
    @State private var date = Date()
    @State private var saving = false

    init(parentID: UUID) {
        self.parentID = parentID
        _parents = Query(filter: #Predicate { $0.id == parentID })
    }

    private var parent: GearEntity? { parents.first }
    private var templates: [ComponentTemplate] {
        guard let parent else { return [] }
        let category = SportCategory(rawValue: parent.categoryRaw) ?? .other
        let subtype = parent.subtypeRaw.flatMap(SportSubtype.init(rawValue:))
        let exact = GearTemplateCatalog.all.filter { $0.category == category && $0.subtype == subtype && !$0.components.isEmpty }
        let pool = exact.isEmpty ? GearTemplateCatalog.templates(for: category).filter { !$0.components.isEmpty } : exact
        var seen = Set<String>()
        return pool.flatMap(\.components).filter { seen.insert($0.id).inserted }
    }
    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    if !templates.isEmpty {
                        Section("Starter-Vorlagen") {
                            ForEach(templates) { t in
                                Button {
                                    selected = t.id
                                    name = DisplayNames.name(for: t)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(DisplayNames.name(for: t))
                                            if t.isSafetyCritical {
                                                Text("Sicherheitsrelevant: nur Prüfhinweise, nie ein Freigabesignal.").font(.footnote).foregroundStyle(Theme.muted)
                                            }
                                        }
                                        Spacer()
                                        if selected == t.id { Image(systemName: "checkmark").accessibilityLabel("Gewählt") }
                                    }
                                    .frame(minHeight: 44)
                                }
                                .foregroundStyle(.primary)
                                .accessibilityIdentifier("componentTemplate.\(t.id)")
                            }
                        }
                    }
                    Section("Teil") {
                        TextField("Name", text: $name).accessibilityIdentifier("componentName")
                        DatePicker("Eingebaut am", selection: $date, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                    }
                }
                .panelRows()
            }
            .paperList()
            .navigationTitle("Komponente hinzufügen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() }.accessibilityIdentifier("componentCancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") { save() }.disabled(trimmed.isEmpty || saving).accessibilityIdentifier("componentSave")
                }
            }
        }
    }

    private func save() {
        guard let parent else { return }
        saving = true
        let item = GearItem(name: trimmed, createdAt: Date(), category: SportCategory(rawValue: parent.categoryRaw) ?? .other)
        Task { if await model.run(.addComponent(parent: parentID, item: item, at: date)) != nil { dismiss() } else { saving = false } }
    }
}

/// Ersetzen, Umbauen oder Ausbauen einer Komponente zu einem (auch rückdatierten) Zeitpunkt (SPEC 4.3–4.5).
struct ComponentActionSheet: View {
    enum Mode { case replace, move, unmount }
    let mode: Mode
    let componentID: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Query private var rows: [GearEntity]
    @Query(sort: \GearEntity.name) private var allGear: [GearEntity]
    @Query private var installations: [InstallationEntity]
    @State private var name = ""
    @State private var date = Date()
    @State private var oldBecomes: GearStatus? = .stored
    @State private var newParent: UUID?
    @State private var loaded = false
    @State private var saving = false
    @FocusState private var nameFocused: Bool

    init(mode: Mode, componentID: UUID) {
        self.mode = mode
        self.componentID = componentID
        _rows = Query(filter: #Predicate { $0.id == componentID })
        _installations = Query(filter: #Predicate { $0.childGearID == componentID && $0.endedAt == nil })
    }

    private var component: GearEntity? { rows.first }
    private var currentParent: UUID? { installations.first?.parentGearID }
    private var candidates: [GearEntity] {
        allGear.filter { $0.id != componentID && $0.id != currentParent && $0.statusRaw != GearStatus.archived.rawValue }
    }
    private var title: String {
        switch mode { case .replace: "Ersetzen"; case .move: "Umbauen"; case .unmount: "Ausbauen" }
    }
    private var canConfirm: Bool {
        guard !saving else { return false }
        switch mode {
        case .replace: return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .move: return newParent != nil
        case .unmount: return true
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    switch mode {
                    case .replace:
                        Section {
                            TextField("Name des neuen Teils", text: $name).focused($nameFocused).accessibilityIdentifier("replaceName")
                        } footer: {
                            Text("Das neue Teil beginnt bei null. Der Verschleiß des alten Teils bleibt erhalten und bleibt unter „Frühere Komponenten“ aufrufbar.")
                                .foregroundStyle(Theme.muted)
                        }
                        Section("Altes Teil") {
                            Picker("Danach", selection: $oldBecomes) {
                                Text("Einlagern").tag(GearStatus?.some(.stored))
                                Text("Ausmustern").tag(GearStatus?.some(.retired))
                                Text("Unverändert").tag(GearStatus?.none)
                            }
                            .accessibilityIdentifier("replaceOldStatus")
                        }
                    case .move:
                        Section("Neu verbauen in") {
                            ForEach(candidates, id: \.id) { g in
                                Button {
                                    newParent = g.id
                                } label: {
                                    HStack {
                                        Text(g.name)
                                        Spacer()
                                        if newParent == g.id { Image(systemName: "checkmark").accessibilityLabel("Gewählt") }
                                    }
                                    .frame(minHeight: 44)
                                }
                                .foregroundStyle(.primary)
                                .accessibilityIdentifier("movePick.\(g.name)")
                            }
                        }
                    case .unmount:
                        Section { Text("Das Teil bleibt mit seiner Historie bestehen und kann später wieder verbaut werden.") }
                    }
                    Section {
                        DatePicker("Zeitpunkt", selection: $date, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                    } footer: {
                        Text("Ein früherer Zeitpunkt ist möglich. Die Nutzung dazwischen wird neu zugeordnet.")
                            .foregroundStyle(Theme.muted)
                    }
                }
                .panelRows()
            }
            .paperList()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() }.accessibilityIdentifier("componentActionCancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button(title) { confirm() }.disabled(!canConfirm).accessibilityIdentifier("\(mode)Confirm")
                }
            }
            .keyboardDoneButton($nameFocused)
            .onAppear {
                guard !loaded, let component else { return }
                loaded = true
                name = component.name
            }
        }
    }

    private func confirm() {
        guard let component else { return }
        saving = true
        let command: GearCommand
        switch mode {
        case .replace:
            let item = GearItem(name: name, createdAt: Date(), category: SportCategory(rawValue: component.categoryRaw) ?? .other,
                                subtype: component.subtypeRaw.flatMap(SportSubtype.init(rawValue:)))
            command = .replaceComponent(old: componentID, with: item, oldBecomes: oldBecomes, at: date)
        case .move:
            guard let newParent else { return }
            command = .moveComponent(child: componentID, to: newParent, at: date)
        case .unmount:
            command = .unmountComponent(child: componentID, at: date)
        }
        Task { if await model.run(command) != nil { dismiss() } else { saving = false } }
    }
}
