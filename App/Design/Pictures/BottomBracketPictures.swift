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

    /// Round outboard cup seen at an angle, with deep tool notches all around.
    private static func toolRing(_ canvas: PictureCanvas, x: Double, tone: Tone) {
        canvas.at(x, 85, scaleX: 0.55) {
            canvas.puff(PictureCanvas.circle(0, 0, 80), 0.95, edge: 12, tone: tone, low: 0.55)
            for i in 0..<8 {
                canvas.at(0, 0, angle: Double(i) / 8 * 2 * .pi) {
                    canvas.hole(PictureCanvas.rounded(57, -14, 30, 28, 4))
                }
            }
            canvas.disk(0, 0, 44, 0.35, tone: .calm)
            canvas.disk(0, 0, 32, 0.8, tone: .alu)
        }
    }

    private static let external = Picture(id: "part.bbExternal", group: .bottomBrackets, colorways: [.red, .alu, .blue],
        side: PictureDrawing(width: 270, height: 170, relief: 0.85) { canvas, style in
            // Two notched cups screwed onto the frame shell from outside, with the hook spanner on one.
            thread(canvas, x: 70, y: 40, w: 90, h: 90, pitch: 14, depth: 8, tone: .alu)
            toolRing(canvas, x: 55, tone: style.tone)
            toolRing(canvas, x: 165, tone: style.tone)
            canvas.rope(SVGPath.path("M168 20C222 4 232 60 214 92L262 160"), width: 22, 1, tone: .black, low: 0.55)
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
        side: PictureDrawing(width: 300, height: 180, relief: 0.85) { canvas, style in
            // Two smooth sleeves screwing into each other: bare thread in the middle and a turning arrow above it.
            thread(canvas, x: 105, y: 72, w: 90, h: 76, pitch: 15, depth: 8, tone: .alu)
            for x in [30.0, 190.0] {
                canvas.puff(PictureCanvas.rounded(x, 55, 80, 110, 6), 0.85, edge: 44, tone: style.tone, low: 0.3)
            }
            for x in [6.0, 266.0] {
                canvas.puff(PictureCanvas.rounded(x, 38, 28, 142, 8), 0.95, edge: 10, tone: style.tone, low: 0.5)
            }
            canvas.rope(SVGPath.path("M100 40Q150 -2 196 36"), width: 13, 1, tone: .steel, low: 0.7)
            canvas.polygon([(212, 52), (180, 48), (206, 18)], 1, tone: .steel)
        })

    private static let t47 = Picture(id: "part.bbT47", group: .bottomBrackets, colorways: [.gold, .black, .petrol],
        side: PictureDrawing(width: 210, height: 200, relief: 0.85) { canvas, style in
            // One very wide, fat barrel with a coarse thread and a big open bore.
            thread(canvas, x: 10, y: 6, w: 160, h: 188, pitch: 32, depth: 18, tone: style.tone)
            canvas.puff(PictureCanvas.ellipse(170, 100, 36, 82), 0.95, edge: 10, tone: style.tone, low: 0.55)
            canvas.fill(PictureCanvas.ellipse(170, 100, 27, 64), 0.4, tone: .calm)
            canvas.hole(PictureCanvas.ellipse(172, 100, 18, 48))
        })
}
