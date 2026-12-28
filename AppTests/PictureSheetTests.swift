import UIKit
import XCTest
@testable import Eingelaufen

/// Writes the overview sheets of the catalogue (light and dark, list size without labels and large with names)
/// into the folder named by `PICTURE_SHEET_DIR`; skipped without it. Run via `scripts/picture-sheets.sh`.
final class PictureSheetTests: XCTestCase {
    private struct Cell {
        var picture: Picture
        var view: PictureViewKind
        var label: String { view == .sole ? "\(picture.name), Sohle" : picture.name }
    }

    private func cells(_ group: PictureGroup) -> [Cell] {
        let pictures = PictureCatalog.all.filter { $0.group == group }
        return pictures.map { Cell(picture: $0, view: .side) }
            + pictures.filter { $0.sole != nil }.map { Cell(picture: $0, view: .sole) }
    }

    func testWriteOverviewSheets() throws {
        guard let folder = ProcessInfo.processInfo.environment["PICTURE_SHEET_DIR"] else {
            throw XCTSkip("PICTURE_SHEET_DIR is not set")
        }
        let url = URL(fileURLWithPath: folder, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let groups = PictureGroup.allCases.map { ($0.name, cells($0)) }
        for dark in [false, true] {
            let mode = dark ? "dunkel" : "hell"
            try sheet(groups, cell: 58, columns: 10, labels: false, dark: dark)
                .write(to: url.appendingPathComponent("tafel-liste-\(mode).png"))
            try sheet(groups, cell: 140, columns: 8, labels: true, dark: dark)
                .write(to: url.appendingPathComponent("tafel-gross-\(mode).png"))
            for (index, group) in PictureGroup.allCases.enumerated() {
                try sheet([(group.name, cells(group))], cell: 180, columns: 4, labels: true, dark: dark)
                    .write(to: url.appendingPathComponent("gruppe-\(index + 1)-\(group.rawValue)-\(mode).png"))
            }
        }
        // Blind check: list size, shuffled, numbered only; the key stays in a separate file.
        var shuffled = PictureGroup.allCases.flatMap(cells)
        var generator = SeededGenerator(state: 23122026)
        shuffled.shuffle(using: &generator)
        for (page, start) in stride(from: 0, to: shuffled.count, by: 40).enumerated() {
            let cells = Array(shuffled[start..<min(start + 40, shuffled.count)])
            try sheet([("Seite \(page + 1)", cells)], cell: 58, columns: 8, labels: false, dark: false, firstNumber: start + 1)
                .write(to: url.appendingPathComponent("blind-hell-\(page + 1).png"))
        }
        let key = shuffled.enumerated().map { "\($0.offset + 1)\t\($0.element.picture.id)\t\($0.element.label)" }
        try key.joined(separator: "\n").write(to: url.appendingPathComponent("blind-key.tsv"), atomically: true, encoding: .utf8)
    }

    /// Cell size in points; every picture is drawn at 2x.
    private func sheet(_ groups: [(String, [Cell])], cell: CGFloat, columns: Int, labels: Bool, dark: Bool,
                       firstNumber: Int? = nil) -> Data {
        let numbers = firstNumber != nil
        let gap: CGFloat = 8, margin: CGFloat = 16, title: CGFloat = 34, label: CGFloat = labels || numbers ? 30 : 0
        let width = margin * 2 + CGFloat(columns) * cell + CGFloat(columns - 1) * gap
        let rows = groups.map { ($0.1.count + columns - 1) / columns }
        let height = margin * 2 + rows.reduce(0) { $0 + title + CGFloat($1) * (cell + label + gap) }
        let background = UIColor(hex: dark ? 0x17110D : 0xF1EDE5), panel = UIColor(hex: dark ? 0x241C17 : 0xFFFDF9)
        let text = UIColor(hex: dark ? 0xFBF3E8 : 0x241A14)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).pngData { context in
            background.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            var y = margin, number = (firstNumber ?? 1) - 1
            for (index, group) in groups.enumerated() {
                (group.0 as NSString).draw(at: CGPoint(x: margin, y: y + 4), withAttributes: [
                    .font: DisplayFont.uiFont(size: cell < 100 ? 16 : 22), .foregroundColor: text,
                ])
                y += title
                for (i, item) in group.1.enumerated() {
                    number += 1
                    let x = margin + CGFloat(i % columns) * (cell + gap)
                    let top = y + CGFloat(i / columns) * (cell + label + gap)
                    let rect = CGRect(x: x, y: top, width: cell, height: cell)
                    panel.setFill()
                    UIBezierPath(roundedRect: rect, cornerRadius: cell * 0.16).fill()
                    // Each shape appears in its first colourway, parts with wear at 60 % of the limit.
                    let request = PictureRequest(id: item.picture.id, view: item.view, wear: 0.6,
                                                 width: Int(cell * 2), height: Int(cell * 2), dark: dark)
                    if let image = PictureRenderer.image(request) { UIImage(cgImage: image).draw(in: rect) }
                    if labels || numbers {
                        ((numbers ? "\(number)" : item.label) as NSString).draw(
                            in: CGRect(x: x, y: top + cell + 1, width: cell, height: label),
                            withAttributes: [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: text,
                                             .paragraphStyle: paragraph])
                    }
                }
                y += CGFloat(rows[index]) * (cell + label + gap)
            }
        }
    }
}

private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state
    }
}
