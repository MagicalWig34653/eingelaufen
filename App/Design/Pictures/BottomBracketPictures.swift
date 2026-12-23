import CoreGraphics
import Foundation

enum BottomBracketPictures {
    static let all: [Picture] = [external, squareTaper, pressFit, pressIn, threadedPressFit, t47]

    /// Sawtooth block: a thread seen from the side, crests on the top and bottom edge.
    private static func thread(_ canvas: PictureCanvas, x: Double, y: Double, w: Double, h: Double,
                               pitch: Double, depth: Double, tone: Tone?) {
        let count = max(1, Int(w / pitch))
        let step: Double = w / Double(count)
        var points: [(Double, Double)] = []
        for i in 0..<count {
            let left: Double = x + Double(i) * step
            points.append((left, y + depth))
            points.append((left + step * 0.5, y))
        }
        points.append((x + w, y + depth))
        for i in 0..<count {
            let right: Double = x + w - Double(i) * step
            points.append((right, y + h - depth))
            points.append((right - step * 0.5, y + h))
        }
        points.append((x, y + h - depth))
        canvas.polygon(points, 0.65, tone: tone)
        for i in 0..<count {
            let left: Double = x + Double(i) * step
            canvas.stroke(PictureCanvas.line([(left + step, y + depth), (left + step * 0.5, y + h - depth)]),
                          width: step * 0.3, 0.3, tone: tone)
        }
    }

    /// Round tool ring of an outboard cup, seen at an angle: notches cut into the rim, not along a straight edge.
    private static func toolRing(_ canvas: PictureCanvas, x: Double, tone: Tone) {
        canvas.at(x + 10, 85, scaleX: 0.46) { canvas.disk(0, 0, 76, 0.55, tone: tone) }
        canvas.at(x, 85, scaleX: 0.46) {
            canvas.puff(PictureCanvas.circle(0, 0, 76), 0.95, edge: 12, tone: tone, low: 0.55)
            for i in 0..<10 {
                canvas.at(0, 0, angle: Double(i) / 10 * 2 * .pi) {
                    canvas.hole(PictureCanvas.rounded(62, -10, 22, 20, 4))
                }
            }
            canvas.disk(0, 0, 46, 0.35, tone: .calm)
            canvas.disk(0, 0, 36, 0.8, tone: .alu)
        }
    }

    private static let external = Picture(id: "part.bbExternal", group: .bottomBrackets, colorways: [.red, .alu, .blue],
        side: PictureDrawing(width: 230, height: 170, relief: 0.85) { canvas, style in
            toolRing(canvas, x: 176, tone: style.tone)
            canvas.rope(PictureCanvas.line([(178, 85), (218, 85)]), width: 24, 0.95, tone: .steel)
            thread(canvas, x: 138, y: 36, w: 32, h: 98, pitch: 8, depth: 5, tone: .alu)
            // Narrow frame shell between the two cups.
            canvas.puff(PictureCanvas.rounded(88, 40, 52, 90, 5), 0.7, edge: 24, tone: .calm, low: 0.25)
            thread(canvas, x: 58, y: 36, w: 32, h: 98, pitch: 8, depth: 5, tone: .alu)
            toolRing(canvas, x: 46, tone: style.tone)
            canvas.rope(PictureCanvas.line([(46, 85), (12, 85)]), width: 28, 1, tone: .steel)
            canvas.disk(12, 85, 9, 0.35, tone: .calm)
        })

    private static let squareTaper = Picture(id: "part.bbSquareTaper", group: .bottomBrackets, colorways: [.steel, .black, .gold],
        side: PictureDrawing(width: 220, height: 120, relief: 0.85) { canvas, style in
            // Axle with tapered square ends and crank bolts.
            canvas.polygon([(4, 48), (48, 40), (48, 80), (4, 72)], 0.9, tone: .alu)
            canvas.polygon([(216, 48), (172, 40), (172, 80), (216, 72)], 0.9, tone: .alu)
            canvas.box(8, 57, 34, 6, radius: 2, 0.5, tone: .alu)
            canvas.box(178, 57, 34, 6, radius: 2, 0.5, tone: .alu)
            canvas.box(44, 46, 132, 28, 0.6, tone: .steel)
            canvas.puff(PictureCanvas.rounded(62, 24, 96, 72, 8), 0.85, edge: 20, tone: style.tone, low: 0.35)
            thread(canvas, x: 48, y: 16, w: 24, h: 88, pitch: 8, depth: 5, tone: .alu)
            thread(canvas, x: 148, y: 16, w: 24, h: 88, pitch: 8, depth: 5, tone: .alu)
        })

    /// Flanged press-fit cup at an angle: flange on the left, open end with bearing on the right.
    private static func flangedCup(_ canvas: PictureCanvas, tone: Tone) {
        canvas.fill(PictureCanvas.ellipse(16, 80, 14, 76), 0.6, tone: tone)
        canvas.box(16, 4, 12, 152, 0.7, tone: tone)
        canvas.puff(PictureCanvas.ellipse(28, 80, 14, 76), 0.85, edge: 8, tone: tone, low: 0.45)
        canvas.puff(PictureCanvas.rounded(28, 22, 50, 116, 3), 0.75, edge: 36, tone: tone, low: 0.3)
        canvas.puff(PictureCanvas.ellipse(78, 80, 27, 58), 0.95, edge: 7, tone: tone, low: 0.55)
        // Bearing ring and bore.
        canvas.fill(PictureCanvas.ellipse(79, 80, 21, 47), 0.3, tone: .black)
        canvas.fill(PictureCanvas.ellipse(79, 80, 17, 39), 0.9, tone: .alu)
        canvas.fill(PictureCanvas.ellipse(80, 80, 12, 29), 0.3, tone: .calm)
        canvas.hole(PictureCanvas.ellipse(80, 80, 8, 20))
    }

    private static let pressFit = Picture(id: "part.bbPressFit", group: .bottomBrackets, colorways: [.black, .red, .alu],
        side: PictureDrawing(width: 226, height: 160, relief: 0.85) { canvas, style in
            flangedCup(canvas, tone: style.tone)
            canvas.at(226, 0, scaleX: -1) { flangedCup(canvas, tone: style.tone) }
        })

    private static func bearing(_ canvas: PictureCanvas, x: Double, y: Double, r: Double, tone: Tone) {
        canvas.puff(PictureCanvas.circle(x, y, r), 0.95, edge: 8, tone: .alu, low: 0.4)
        canvas.disk(x, y, r * 0.8, 0.3, tone: .steel)
        canvas.disk(x, y, r * 0.74, 0.65, tone: tone)
        canvas.disk(x, y, r * 0.54, 0.3, tone: .steel)
        canvas.disk(x, y, r * 0.48, 0.95, tone: .alu)
        canvas.hole(x, y, r * 0.34)
    }

    private static let pressIn = Picture(id: "part.bbPressIn", group: .bottomBrackets, colorways: [.black, .orange, .blue],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            bearing(canvas, x: 66, y: 66, r: 64, tone: style.tone)
            bearing(canvas, x: 134, y: 134, r: 64, tone: style.tone)
        })

    private static let threadedPressFit = Picture(id: "part.bbThreadedPressFit", group: .bottomBrackets,
        colorways: [.blue, .alu, .gold],
        side: PictureDrawing(width: 210, height: 120, relief: 0.85) { canvas, style in
            // Male half: collar, smooth shell and a long threaded sleeve reaching into the other cup.
            thread(canvas, x: 62, y: 34, w: 82, h: 52, pitch: 10, depth: 6, tone: .alu)
            canvas.puff(PictureCanvas.rounded(12, 14, 56, 92, 6), 0.8, edge: 26, tone: style.tone, low: 0.3)
            canvas.box(2, 2, 18, 116, radius: 6, 0.95, tone: style.tone)
            // Female half.
            canvas.puff(PictureCanvas.rounded(150, 14, 48, 92, 6), 0.8, edge: 26, tone: style.tone, low: 0.3)
            canvas.box(190, 2, 18, 116, radius: 6, 0.95, tone: style.tone)
            canvas.fill(PictureCanvas.ellipse(154, 60, 7, 30), 0.15, tone: .calm)
        })

    private static let t47 = Picture(id: "part.bbT47", group: .bottomBrackets, colorways: [.gold, .black, .petrol],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            // Collar of the far cup, then the fat shell tube.
            canvas.puff(PictureCanvas.ellipse(150, 100, 40, 86), 0.7, edge: 10, tone: style.tone, low: 0.4)
            canvas.puff(PictureCanvas.rounded(64, 8, 82, 184, 4), 0.75, edge: 60, tone: .steel, low: 0.25)
            canvas.puff(PictureCanvas.ellipse(64, 100, 52, 92), 0.9, edge: 8, tone: .alu, low: 0.55)
            // Near cup sunk into the shell: notched ring, thread, very large bore.
            canvas.fill(PictureCanvas.ellipse(64, 100, 43, 79), 0.25, tone: .calm)
            canvas.puff(PictureCanvas.ellipse(65, 100, 39, 73), 0.75, edge: 8, tone: style.tone, low: 0.45)
            canvas.at(65, 100, scaleX: 0.53) {
                for i in 0..<8 {
                    canvas.at(0, 0, angle: Double(i) / 8 * 2 * .pi) {
                        canvas.box(56, -7, 16, 14, radius: 3, 0.25, tone: .calm)
                    }
                }
            }
            canvas.fill(PictureCanvas.ellipse(66, 100, 29, 55), 0.2, tone: .black)
            canvas.stroke(PictureCanvas.ellipse(70, 100, 22, 47), width: 4, 0.6, tone: .alu)
            canvas.stroke(PictureCanvas.ellipse(75, 100, 16, 39), width: 4, 0.5, tone: .alu)
        })
}
