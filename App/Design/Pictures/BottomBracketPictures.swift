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

    /// Flange with tool notches bitten out of its outer edge; `dir` 1 has the outer edge left, -1 right.
    private static func notchedFlange(_ canvas: PictureCanvas, x: Double, y: Double, w: Double, h: Double,
                                      dir: Double, tone: Tone) {
        canvas.puff(PictureCanvas.rounded(x, y, w, h, 4), 0.95, edge: 7, tone: tone, low: 0.5)
        let depth: Double = w * 0.42
        let left: Double = dir > 0 ? x - 1 : x + w - depth + 1
        for k in [0.16, 0.39, 0.61, 0.84] {
            canvas.hole(PictureCanvas.rounded(left, y + h * k - h * 0.055, depth, h * 0.11, 2))
        }
    }

    private static let external = Picture(id: "part.bbExternal", group: .bottomBrackets, colorways: [.red, .alu, .blue],
        side: PictureDrawing(width: 200, height: 140, relief: 0.85) { canvas, style in
            canvas.box(62, 52, 76, 36, radius: 3, 0.6, tone: .calm)
            canvas.box(70, 56, 60, 8, radius: 3, 0.85, tone: .alu)
            thread(canvas, x: 30, y: 30, w: 34, h: 80, pitch: 9, depth: 6, tone: .alu)
            thread(canvas, x: 136, y: 30, w: 34, h: 80, pitch: 9, depth: 6, tone: .alu)
            notchedFlange(canvas, x: 4, y: 8, w: 28, h: 124, dir: 1, tone: style.tone)
            notchedFlange(canvas, x: 168, y: 8, w: 28, h: 124, dir: -1, tone: style.tone)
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

    /// Smooth cup with collar; `dir` 1 puts the shell right of the collar, -1 left of it.
    private static func smoothCup(_ canvas: PictureCanvas, x: Double, y: Double, dir: Double, tone: Tone) {
        canvas.at(x, y, scaleX: dir) {
            canvas.puff(SVGPath.path("M10 8 L66 8 Q80 12 80 26 L80 66 Q80 80 66 84 L10 84 Z"), 0.75, edge: 26, tone: tone, low: 0.3)
            canvas.box(0, 0, 16, 92, radius: 6, 0.95, tone: tone)
            canvas.fill(PictureCanvas.ellipse(72, 46, 8, 25), 0.2, tone: .calm)
        }
    }

    private static let pressFit = Picture(id: "part.bbPressFit", group: .bottomBrackets, colorways: [.black, .red, .alu],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            smoothCup(canvas, x: 6, y: 8, dir: 1, tone: style.tone)
            smoothCup(canvas, x: 194, y: 100, dir: -1, tone: style.tone)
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

    private static func wideCup(_ canvas: PictureCanvas, x: Double, dir: Double, tone: Tone) {
        canvas.at(x, 0, scaleX: dir) {
            thread(canvas, x: 22, y: 14, w: 36, h: 172, pitch: 6, depth: 4, tone: .alu)
            notchedFlange(canvas, x: 0, y: 2, w: 26, h: 196, dir: 1, tone: tone)
            canvas.fill(PictureCanvas.ellipse(52, 100, 6, 66), 0.2, tone: .calm)
        }
    }

    private static let t47 = Picture(id: "part.bbT47", group: .bottomBrackets, colorways: [.gold, .black, .petrol],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            wideCup(canvas, x: 20, dir: 1, tone: style.tone)
            wideCup(canvas, x: 180, dir: -1, tone: style.tone)
        })
}
