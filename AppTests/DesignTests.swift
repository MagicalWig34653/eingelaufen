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
}
