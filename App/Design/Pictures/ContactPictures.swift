import CoreGraphics
import Foundation

enum ContactPictures {
    static let all: [Picture] = [barTape, grips, brakeShifter, pedalRoad, pedalMountain, pedalPlatform]

    private static let barTape = Picture(id: "part.barTape", group: .accessories, colorways: [.red, .black, .white, .petrol],
        side: PictureDrawing(width: 200, height: 180, relief: 0.85, material: .rubber) { canvas, style in
            // Loose end running off the roll.
            canvas.puff(SVGPath.path("M72 136 C120 140 140 96 196 112 L188 154 C146 140 128 180 72 172 Z"), 0.6, edge: 8,
                        tone: style.tone, low: 0.3)
            canvas.puff(PictureCanvas.circle(76, 90, 74), 0.85, edge: 14, tone: style.tone, low: 0.35)
            for r in [62.0, 50.0, 38.0] {
                canvas.stroke(PictureCanvas.circle(76, 90, r), width: 4, 0.45, tone: style.tone)
            }
            canvas.disk(76, 90, 29, 1, tone: .sand)
            canvas.hole(76, 90, 19)
        })

    private static func grip(_ canvas: PictureCanvas, y: Double, x: Double, tone: Tone) {
        canvas.at(x, y) {
            canvas.puff(PictureCanvas.rounded(18, 6, 130, 52, 10), 0.75, edge: 22, tone: tone, low: 0.3)
            for i in 0..<7 {
                canvas.box(40 + Double(i) * 14, 10, 5, 44, radius: 2, 0.45, tone: tone)
            }
            canvas.box(0, 0, 28, 64, radius: 6, 0.95, tone: .alu)
            canvas.disk(14, 32, 6, 0.3, tone: .calm)
            canvas.box(146, 2, 16, 60, radius: 7, 0.9, tone: .black)
        }
    }

    private static let grips = Picture(id: "part.grips", group: .accessories, colorways: [.black, .gum, .olive, .red],
        side: PictureDrawing(width: 196, height: 180, relief: 0.85, material: .rubber) { canvas, style in
            grip(canvas, y: 14, x: 2, tone: style.tone)
            grip(canvas, y: 102, x: 30, tone: style.tone)
        })

    private static let brakeShifter = Picture(id: "part.brakeShifter", group: .accessories, colorways: [.black, .gum, .white],
        side: PictureDrawing(width: 190, height: 210, relief: 0.85, material: .rubber) { canvas, style in
            // Drop bar behind the hood.
            canvas.rope(SVGPath.path("M4 84 L66 84 C110 84 124 112 122 140"), width: 20, 0.55, tone: .steel)
            // Shift paddle behind the brake blade.
            canvas.rope(SVGPath.path("M112 92 C108 128 100 150 82 172"), width: 18, 0.7, tone: .alu)
            // Brake blade.
            canvas.rope(SVGPath.path("M142 76 C172 110 172 160 144 200"), width: 19, 0.95, tone: .alu)
            // Hood with the tall horn.
            canvas.puff(SVGPath.path("M44 66 C78 58 108 56 124 40 C134 4 168 -2 176 26 C182 52 172 84 148 98 C110 108 70 104 44 100 Z"),
                        0.9, edge: 24, tone: style.tone, low: 0.4)
            canvas.box(42, 64, 14, 40, radius: 4, 1, tone: .alu)
        })

    /// Pedal spindle on the left with wrench flat.
    private static func spindle(_ canvas: PictureCanvas, from: Double, to: Double, y: Double) {
        canvas.box(from, y - 9, to - from, 18, radius: 3, 0.65, tone: .steel)
        canvas.box(from + 14, y - 16, 14, 32, radius: 3, 0.85, tone: .alu)
    }

    private static let pedalRoad = Picture(id: "part.pedalRoad", group: .accessories, colorways: [.black, .red, .white],
        side: PictureDrawing(width: 204, height: 180, relief: 0.85) { canvas, style in
            spindle(canvas, from: 2, to: 76, y: 80)
            // Wide teardrop body, its side wall showing below (three quarter view).
            let body = SVGPath.path("M124 4C171 4 198 33 194 72C190 105 168 122 160 148L100 148C90 122 58 110 58 70C58 30 81 4 124 4Z")
            canvas.at(6, 12) { canvas.puff(body, 0.45, edge: 10, tone: .calm, low: 0.3) }
            canvas.puff(body, 0.75, edge: 18, tone: style.tone, low: 0.35)
            canvas.puff(PictureCanvas.rounded(86, 34, 82, 68, 26), 0.95, edge: 8, tone: .alu, low: 0.6)
            // Rear latch jaw.
            canvas.puff(PictureCanvas.rounded(88, 138, 84, 36, 11), 1, edge: 10, tone: .steel, low: 0.45)
            canvas.box(100, 136, 60, 9, radius: 3, 0.25, tone: .black)
            canvas.disk(102, 159, 6, 0.4, tone: .calm)
            canvas.disk(158, 159, 6, 0.4, tone: .calm)
        })

    private static let pedalMountain = Picture(id: "part.pedalMountain", group: .accessories, colorways: [.alu, .black, .orange],
        side: PictureDrawing(width: 200, height: 180, relief: 0.85) { canvas, style in
            spindle(canvas, from: 6, to: 90, y: 90)
            canvas.puff(PictureCanvas.rounded(76, 68, 70, 44, 12), 0.7, edge: 14, tone: style.tone, low: 0.35)
            // Open clip claws above and below.
            for flip in [1.0, -1.0] {
                canvas.at(132, 90, scaleY: flip) {
                    canvas.rope(SVGPath.path("M-34 -20 L-44 -62 Q-44 -76 -28 -74 L8 -66"), width: 15, 0.95, tone: style.tone)
                    canvas.rope(SVGPath.path("M14 -20 L48 -48 Q58 -58 52 -68 L34 -76"), width: 15, 0.95, tone: .steel)
                    canvas.disk(14, -24, 10, 1, tone: .alu)
                    canvas.disk(14, -24, 4, 0.3, tone: .calm)
                }
            }
        })

    private static let pedalPlatform = Picture(id: "part.pedalPlatform", group: .accessories, colorways: [.petrol, .black, .red, .alu],
        side: PictureDrawing(width: 200, height: 180, relief: 0.85) { canvas, style in
            spindle(canvas, from: 2, to: 52, y: 90)
            // Pins standing out around the frame.
            for x in [62.0, 96.0, 130.0, 164.0] {
                canvas.box(x, 4, 14, 26, radius: 3, 1, tone: .alu)
                canvas.box(x, 150, 14, 26, radius: 3, 1, tone: .alu)
            }
            canvas.puff(PictureCanvas.rounded(48, 22, 146, 136, 14), 0.75, edge: 12, tone: style.tone, low: 0.4)
            canvas.hole(PictureCanvas.rounded(66, 40, 48, 38, 7))
            canvas.hole(PictureCanvas.rounded(128, 40, 48, 38, 7))
            canvas.hole(PictureCanvas.rounded(66, 102, 48, 38, 7))
            canvas.hole(PictureCanvas.rounded(128, 102, 48, 38, 7))
            canvas.box(52, 80, 130, 20, radius: 8, 0.9, tone: .steel)
            for x in [57.0, 121.0, 185.0] {
                canvas.disk(x, 31, 5, 1, tone: .alu)
                canvas.disk(x, 149, 5, 1, tone: .alu)
            }
        })
}
