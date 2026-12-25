import CoreText
import GearCore
import UIKit
import XCTest
@testable import Eingelaufen

/// Foundation of the track design: face and licence in the bundle, colours, part pictures, status words.
final class DesignTests: XCTestCase {
    func testHeadlineFaceIsBundledWithItsLicence() throws {
        let font = DisplayFont.uiFont(size: 30)
        XCTAssertTrue(font.familyName.hasPrefix("Anybody"), font.familyName)
        let licence = try XCTUnwrap(Bundle.main.url(forResource: "Anybody-OFL", withExtension: "txt"))
        XCTAssertTrue(try String(contentsOf: licence, encoding: .utf8).contains("SIL OPEN FONT LICENSE"))
    }

    func testHeadlineFaceIsWideAndHeavy() {
        let wide = DisplayFont.uiFont(size: 30)
        let narrow = DisplayFont.uiFont(size: 30, weight: 100, width: 100)
        func advance(_ font: UIFont) -> CGFloat { ("Ausrüstung" as NSString).size(withAttributes: [.font: font]).width }
        XCTAssertGreaterThan(advance(wide), advance(narrow) * 1.15)
    }

    func testAccentFollowsTheDesignInLightAndDark() {
        let accent = UIColor(named: "AccentColor")!
        func hex(_ style: UIUserInterfaceStyle) -> String {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            accent.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&r, green: &g, blue: &b, alpha: &a)
            return String(format: "%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
        }
        XCTAssertEqual(hex(.light), "0F6B61")
        XCTAssertEqual(hex(.dark), "4FD0BF")
    }

    func testPartPictureFollowsNameAndSport() {
        func kind(_ name: String, _ category: SportCategory, _ subtype: SportSubtype? = nil, component: Bool = false) -> ReliefKind? {
            ReliefKind.matching(name: name, category: category, subtype: subtype, isComponent: component)
        }
        XCTAssertEqual(kind("Kette", .cycling, component: true), .chain)
        XCTAssertEqual(kind("Kassette", .cycling, component: true), .cassette)
        XCTAssertEqual(kind("Bremsbeläge", .cycling, component: true), .pad)
        XCTAssertEqual(kind("Hinterreifen", .cycling, component: true), .tire)
        XCTAssertEqual(kind("Blaue Laufschuhe", .running, .roadRunning), .sole)
        XCTAssertEqual(kind("Trailschuhe", .running, .trailRunning), .trailSole)
        XCTAssertEqual(kind("Canyon Endurace", .cycling, .roadBike), .tire)
        XCTAssertNil(kind("Helm", .cycling))
    }

    func testEveryPartPictureRenders() {
        for kind in [ReliefKind.sole, .trailSole, .tire, .chain, .pad, .cassette] {
            for wear in [nil, 0.2, 1.1] as [Double?] {
                XCTAssertNotNil(ReliefRenderer.image(ReliefRequest(kind: kind, wear: wear, pixels: 116, dark: false)), "\(kind)")
            }
        }
    }

    func testStatusWordsSayWhatToDo() {
        let id = UUID()
        func standing(_ value: Double, _ state: RuleState, kind: MaintenanceKind, baseline: IntervalBaseline) -> LimitStanding {
            let status = IntervalStatus(rule: MaintenanceRule(gearID: id, kind: kind, metric: .distance, intervalValue: 700_000),
                                        baseline: baseline, value: .measured(value, isComplete: true), state: state)
            return GearMaintenanceReport(gearID: id, intervals: [status]).standing!
        }
        let soon = standing(655_000, .dueSoon, kind: .inspected, baseline: .sinceTracking)
        XCTAssertEqual(LimitTexts.status(soon), "Bald prüfen, noch 45 km")
        XCTAssertEqual(LimitTexts.headline(name: "Blaue Laufschuhe", standing: soon), "Blaue Laufschuhe: bald prüfen")
        let lube = standing(712_000, .due, kind: .lubricated, baseline: .lastMaintenance(.init(timeIntervalSince1970: 0)))
        XCTAssertEqual(LimitTexts.status(lube), "Schmieren, 712 km seit dem letzten Mal")
        XCTAssertEqual(LimitTexts.headline(name: "Rennrad, Kette", standing: lube), "Rennrad, Kette: schmieren")
        XCTAssertEqual(LimitTexts.status(standing(730_000, .due, kind: .inspected, baseline: .sinceTracking)),
                       "Prüfen, 30 km über deiner Grenze")
    }

    private func standing(ratio: Double, state: RuleState, value: Double, limit: Double, kind: MaintenanceKind = .inspected) -> LimitStanding {
        let rule = MaintenanceRule(gearID: UUID(), kind: kind, metric: .distance, intervalValue: limit)
        let status = IntervalStatus(rule: rule, baseline: .sinceTracking, value: .measured(value, isComplete: true), state: state)
        return LimitStanding(gearID: rule.gearID, ratio: ratio, state: state, source: .interval(status))
    }

    func testPartTileSaysWhatIsLeftOrWhatToDo() {
        XCTAssertEqual(LimitTexts.short(standing(ratio: 0.5, state: .belowInterval, value: 350_000, limit: 700_000)), "in 350 km")
        XCTAssertEqual(LimitTexts.short(standing(ratio: 1.1, state: .due, value: 770_000, limit: 700_000)), "Prüfen")
        XCTAssertEqual(LimitTexts.short(standing(ratio: 1, state: .due, value: 312_000, limit: 300_000, kind: .lubricated)), "Schmieren")
        XCTAssertEqual(LimitTexts.short(nil), "Nicht beurteilbar")
    }

    /// A bike card never reads as fine while a part cannot be judged (T-09).
    func testBikeCardCountsDueAndUnjudgeableParts() {
        let due = standing(ratio: 1, state: .due, value: 1, limit: 1)
        let fine = standing(ratio: 0.2, state: .belowInterval, value: 1, limit: 5)
        XCTAssertEqual(LimitTexts.parts([]), "Noch keine Teile")
        XCTAssertEqual(LimitTexts.parts([due, fine, nil]), "1 Teil prüfen")
        XCTAssertEqual(LimitTexts.parts([due, due]), "2 Teile prüfen")
        XCTAssertEqual(LimitTexts.parts([fine, fine]), "2 Teile, kein Hinweis fällig")
        XCTAssertEqual(LimitTexts.parts([fine, nil]), "2 Teile, 1 nicht beurteilbar")
        XCTAssertEqual(LimitTexts.parts([nil]), "Nicht beurteilbar")
    }

    /// Without a share a tyre has no tread: the relief would be a plain dark square.
    func testTyreWithoutAShareIsNotDrawn() {
        XCTAssertFalse(ReliefKind.tire.isDrawable(ratio: nil))
        XCTAssertTrue(ReliefKind.tire.isDrawable(ratio: 0.3))
        XCTAssertTrue(ReliefKind.chain.isDrawable(ratio: nil))
    }

    func testGearWithoutReliefHasItsOwnSymbol() {
        let names = ["Helm", "Radschuhe", "Laufrad", "Reifen", "Canyon Endurace"]
        let symbols = names.map { DisplayNames.symbol(forGear: $0, category: .cycling) }
        XCTAssertEqual(Set(symbols).count, names.count, "\(symbols)")
        for symbol in symbols { XCTAssertNotNil(UIImage(systemName: symbol), symbol) }
    }

    func testMissingLimitAsksOnlyForWhatTheSportCounts() {
        XCTAssertFalse(LimitTexts.missingLimitQuestion(.racketSports).contains("Kilometer"))
        XCTAssertTrue(LimitTexts.missingLimitQuestion(.racketSports).contains("Nutzungen"))
        XCTAssertTrue(LimitTexts.missingLimitQuestion(.cycling).contains("Kilometern"))
    }
}
