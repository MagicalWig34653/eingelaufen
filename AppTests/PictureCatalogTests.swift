import CoreGraphics
import XCTest
@testable import Eingelaufen

/// The picture catalogue: stable IDs, names, several colours, and shapes that differ by outline.
final class PictureCatalogTests: XCTestCase {
    static let expected: [PictureGroup: [String]] = [
        .runningShoes: ["daily", "maxCushion", "racePlate", "tempo", "stability", "barefoot", "trackSpike", "crossSpike",
                        "trailLight", "trailRugged", "trailHigh", "winter"].map { "shoe.\($0)" },
        .carbonShoes: ["cutoutPlate", "carbonFrame", "splitToe", "rocker", "bevelHeel", "flareHeel", "twoStage",
                       "airHeel"].map { "shoe.\($0)" },
        .otherShoes: ["hikingBoot", "roadCycling", "offroadCycling", "indoor"].map { "shoe.\($0)" },
        .bikes: ["road", "aero", "endurance", "climbing", "timeTrial", "triathlon", "track", "cyclocross", "gravel",
                 "gravelSuspension", "hardtail", "trail", "enduro", "downhill", "bmx", "city", "stepThrough", "electric",
                 "cargo", "folding", "recumbent", "tandem"].map { "bike.\($0)" },
        .wheels: ["wheelShallow", "wheelMid", "wheelDeep", "wheelDisc", "wheelTriSpoke", "wheelFiveSpoke",
            "wheelWavy", "wheelGravel", "wheelMountain", "wheelBrakeTrack", "wheelDynamo", "rimHooked", "rimHookless",
            "rimTubular", "hub"].map { "part.\($0)" },
        .bottomBrackets: ["bbExternal", "bbSquareTaper", "bbPressFit", "bbPressIn", "bbThreadedPressFit", "bbT47"].map
            { "part.\($0)" },
        .drivetrain: ["cranksetSingle", "cranksetDouble", "cranksetTriple", "cranksetPower", "chainringRound",
            "chainringOval", "cassetteClose", "cassetteWide", "sprocket", "chain", "belt", "derailleurShort",
            "derailleurLong", "frontDerailleur", "hubGear", "shifter", "cable"].map { "part.\($0)" },
        .brakes: ["rotorRound", "rotorWave", "caliperTwo", "caliperFour", "rimBrake", "vBrake", "discPad",
            "rimPad"].map { "part.\($0)" },
        .tires: ["roadTire", "gravelTire", "mountainTire", "studTire", "innerTube", "sealant", "valve"].map {
            "part.\($0)" },
        .accessories: ["roadBar", "flaredBar", "flatBar", "aeroBar", "stem", "headset", "fork", "shock", "saddleLong",
            "saddleShort", "seatpost", "dropper", "cleat", "computer", "light", "bottleCage", "mudguard", "battery",
            "barTape", "grips", "brakeShifter", "pedalRoad", "pedalMountain", "pedalPlatform"].map { "part.\($0)" },
    ]
    /// Pictures that show wear, as far as the template does: profile, lining, teeth.
    static let showingWear = (expected[.runningShoes]! + expected[.carbonShoes]!)
        + ["chain", "cassetteClose", "cassetteWide", "chainringRound", "chainringOval", "sprocket", "discPad", "rimPad",
           "rotorRound", "rotorWave", "roadTire", "gravelTire", "mountainTire", "cleat"].map { "part.\($0)" }

    /// Pixels at list size (58 pt, 2x).
    static let listSize = 116

    func testEveryShapeOfTheMinimumScopeExistsInItsGroup() {
        for group in PictureGroup.allCases {
            XCTAssertEqual(PictureCatalog.all.filter { $0.group == group }.map(\.id), Self.expected[group], "\(group)")
        }
        XCTAssertEqual(Set(PictureCatalog.all.map(\.id)).count, PictureCatalog.all.count)
    }

    func testTheCatalogueHoldsAtLeastSixtyBikeParts() {
        XCTAssertGreaterThanOrEqual(PictureCatalog.all.filter { $0.id.hasPrefix("part.") }.count, 60)
        for group in PictureGroup.allCases { XCTAssertNotEqual(group.name, "pictureGroup.\(group.rawValue)") }
    }

    func testEveryPictureHasAGermanNameAndSeveralColours() {
        for picture in PictureCatalog.all {
            XCTAssertNotEqual(picture.name, "picture.\(picture.id)")
            XCTAssertGreaterThanOrEqual(Set(picture.colorways).count, 3, picture.id)
        }
    }

    func testRunningShoesHaveSideViewAndSole() {
        for id in Self.expected[.runningShoes]! + Self.expected[.carbonShoes]! {
            XCTAssertEqual(PictureCatalog.picture(id)?.views, [.side, .sole], id)
        }
    }

    func testEveryViewRendersVisiblyInLightAndDarkAndChangesWithTheColour() {
        for picture in PictureCatalog.all {
            for view in picture.views {
                for dark in [false, true] {
                    let pixels = Self.pixels(PictureRequest(id: picture.id, view: view, width: Self.listSize, height: Self.listSize, dark: dark))
                    let covered = stride(from: 3, to: pixels.count, by: 4).filter { pixels[$0] > 200 }.count
                    XCTAssertGreaterThan(covered, Self.listSize * Self.listSize / 20, "\(picture.id) \(view) dark \(dark)")
                }
                let first = Self.pixels(PictureRequest(id: picture.id, view: view, width: Self.listSize, height: Self.listSize))
                let second = Self.pixels(PictureRequest(id: picture.id, view: view, colorway: 1, width: Self.listSize, height: Self.listSize))
                XCTAssertNotEqual(first, second, "\(picture.id) \(view)")
            }
        }
    }

    /// Shoes and frames differ by outline.
    func testShoesAndFramesDifferByOutlineNotOnlyByColour() {
        let groups: Set<PictureGroup> = [.runningShoes, .carbonShoes, .otherShoes, .bikes]
        let masks = PictureCatalog.all.filter { groups.contains($0.group) }.map { picture in
            (picture.id, Self.pixels(PictureRequest(id: picture.id, width: Self.listSize, height: Self.listSize)))
        }
        for (i, a) in masks.enumerated() {
            for b in masks.dropFirst(i + 1) {
                XCTAssertGreaterThan(Self.difference(a.1, b.1, outlineOnly: true), 0.06, "\(a.0) and \(b.0) share an outline")
            }
        }
    }

    /// Parts and soles differ by outline or build, compared in grey so that colour alone does not count.
    func testPartsAndSolesDifferByOutlineOrBuild() {
        for view in [PictureViewKind.side, .sole] {
            let images = PictureCatalog.all.filter { $0.views.contains(view) && (view == .sole || $0.id.hasPrefix("part.")) }
                .map { picture in
                    (picture.id, Self.pixels(PictureRequest(id: picture.id, view: view, width: Self.listSize, height: Self.listSize)))
                }
            for (i, a) in images.enumerated() {
                for b in images.dropFirst(i + 1) {
                    XCTAssertGreaterThan(Self.difference(a.1, b.1, outlineOnly: false), 0.08, "\(view): \(a.0) and \(b.0) look alike")
                }
            }
        }
    }

    /// Share of the covered pixels (of either image) that differ, by outline or also by grey value.
    static func difference(_ a: [UInt8], _ b: [UInt8], outlineOnly: Bool) -> Double {
        guard a.count == b.count else { return 1 }
        var union = 0, differing = 0
        for i in stride(from: 0, to: a.count, by: 4) {
            let inA = a[i + 3] > 200, inB = b[i + 3] > 200
            guard inA || inB else { continue }
            union += 1
            let greyA = (Int(a[i]) + Int(a[i + 1]) + Int(a[i + 2])) / 3, greyB = (Int(b[i]) + Int(b[i + 1]) + Int(b[i + 2])) / 3
            if inA != inB || (!outlineOnly && abs(greyA - greyB) > 28) { differing += 1 }
        }
        return Double(differing) / Double(max(1, union))
    }

    func testWearShowsAsShareOfTheLimit() {
        for id in Self.showingWear {
            guard let picture = PictureCatalog.picture(id) else { XCTFail(id); continue }
            let view = picture.views.last!
            let new = Self.pixels(PictureRequest(id: id, view: view, width: 232, height: 232))
            let worn = Self.pixels(PictureRequest(id: id, view: view, wear: 1.05, width: 232, height: 232))
            XCTAssertNotEqual(new, worn, id)
        }
    }

    static func pixels(_ request: PictureRequest) -> [UInt8] {
        guard let image = PictureRenderer.image(request), let data = image.dataProvider?.data else { return [] }
        return [UInt8](data as Data)
    }
}
