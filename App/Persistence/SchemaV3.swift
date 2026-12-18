import Foundation
import GearCore
import SwiftData

/// SchemaV3 (M9.2): wie V2, `GearEntity` bekommt den Kaufpreis (SPEC 5.1 `purchasePriceMinor`). Nur ein neues optionales
/// Attribut, damit V2 → V3 leichtgewichtig migriert (V1 und V2 liegen in TestFlight-Builds).
enum SchemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(3, 0, 0) }

    static var models: [any PersistentModel.Type] {
        SchemaV2.models.filter { $0 != SchemaV1.GearEntity.self } + [GearEntity.self]
    }

    @Model final class GearEntity {
        var id = UUID()
        var name = ""
        var purchaseDate: Date?
        var statusRaw = GearStatus.active.rawValue
        var createdAt = Date(timeIntervalSince1970: 0)
        var categoryRaw = SportCategory.other.rawValue
        var subtypeRaw: String?
        /// Relativer Pfad unter Application Support/Media (ARCHITEKTUR 3.2), im Kern `GearItem.photoPath` (M8).
        var imagePath: String?
        var isFavorite = false
        /// Neu in V3 (M9.2): Kaufpreis in Cent; `nil` = nicht erfasst.
        var purchasePriceMinor: Int?

        init() {}
        init(_ g: GearItem) { update(from: g) }

        func update(from g: GearItem) {
            id = g.id
            name = g.name
            purchaseDate = g.purchaseDate
            statusRaw = g.status.rawValue
            createdAt = g.createdAt
            categoryRaw = g.category.rawValue
            subtypeRaw = g.subtype?.rawValue
            imagePath = g.photoPath
            purchasePriceMinor = g.purchasePriceMinor
        }

        var value: GearItem {
            GearItem(id: id, name: name, purchaseDate: purchaseDate, status: GearStatus(rawValue: statusRaw) ?? .active,
                     createdAt: createdAt, category: SportCategory(rawValue: categoryRaw) ?? .other,
                     subtype: subtypeRaw.flatMap(SportSubtype.init(rawValue:)), photoPath: imagePath,
                     purchasePriceMinor: purchasePriceMinor)
        }
    }
}
