import CoreGraphics
import Foundation

enum DrivetrainPictures {
    static let all: [Picture] = [
        cranksetSingle, cranksetDouble, cranksetTriple, cranksetPower, chainringRound, chainringOval,
        cassetteClose, cassetteWide, sprocket, chain, belt, derailleurShort, derailleurLong, frontDerailleur,
        hubGear, shifter, cable
    ]

    // MARK: Cranks

    private static func crankArm(_ canvas: PictureCanvas, from: (Double, Double), to: (Double, Double), tone: Tone) {
        canvas.rope(PictureCanvas.line([from, to]), width: 25, 1, tone: tone, low: 0.6)
        canvas.disk(from.0, from.1, 21, 0.9, tone: tone)
        canvas.disk(from.0, from.1, 8, 0.3, tone: .calm)
        canvas.disk(to.0, to.1, 17, 1, tone: tone)
        canvas.hole(to.0, to.1, 7)
    }

    /// Open toothed ring drawn as a stroke, so rings behind stay visible through it.
    private static func openRing(_ canvas: PictureCanvas, r: Double, height: Double, tone: Tone) {
        canvas.stroke(PictureCanvas.circle(0, 0, r - 8), width: 16, height, tone: tone)
        let teeth = Int(r / 3.2)
        for i in 0..<teeth {
            let a: Double = Double(i) / Double(teeth) * 2 * .pi
            canvas.at(0, 0, angle: a) {
                canvas.polygon([(r - 2, -6), (r + 8, -2.5), (r + 8, 2.5), (r - 2, 6)], height, tone: tone)
            }
        }
    }

    private static func spider(_ canvas: PictureCanvas, r: Double, height: Double, tone: Tone) {
        for i in 0..<5 {
            let a: Double = Double(i) / 5 * 2 * .pi - 0.3
            canvas.rope(PictureCanvas.line([(0, 0), (cos(a) * (r - 10), sin(a) * (r - 10))]), width: 14, height, tone: tone)
        }
    }

    private static let cranksetSingle = Picture(id: "part.cranksetSingle", group: .drivetrain, colorways: [.black, .alu, .red],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            canvas.at(92, 92) {
                openRing(canvas, r: 80, height: 0.65, tone: .steel)
                spider(canvas, r: 80, height: 0.75, tone: style.tone)
            }
            crankArm(canvas, from: (92, 92), to: (178, 180), tone: style.tone)
        })

    private static let cranksetDouble = Picture(id: "part.cranksetDouble", group: .drivetrain, colorways: [.alu, .black, .gold],
        side: PictureDrawing(width: 190, height: 210, relief: 0.85) { canvas, style in
            canvas.at(58, 94, scaleX: 0.55) { openRing(canvas, r: 84, height: 0.55, tone: .steel) }
            canvas.at(124, 94, scaleX: 0.55) {
                openRing(canvas, r: 66, height: 0.8, tone: .alu)
                spider(canvas, r: 66, height: 0.85, tone: style.tone)
            }
            crankArm(canvas, from: (124, 94), to: (150, 192), tone: style.tone)
        })

    private static let cranksetTriple = Picture(id: "part.cranksetTriple", group: .drivetrain, colorways: [.black, .red, .blue],
        side: PictureDrawing(width: 210, height: 200, relief: 0.85) { canvas, style in
            // Three rings on one axle, seen at an angle: each smaller one sits further out and higher in relief.
            canvas.at(70, 100, scaleX: 0.62) { openRing(canvas, r: 86, height: 0.45, tone: .steel) }
            canvas.at(98, 100, scaleX: 0.62) { openRing(canvas, r: 64, height: 0.7, tone: .alu) }
            canvas.at(124, 100, scaleX: 0.62) {
                openRing(canvas, r: 42, height: 0.9, tone: style.tone)
                spider(canvas, r: 42, height: 0.9, tone: style.tone)
            }
            crankArm(canvas, from: (124, 100), to: (184, 180), tone: style.tone)
        })

    private static let cranksetPower = Picture(id: "part.cranksetPower", group: .drivetrain, colorways: [.red, .petrol, .orange],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            canvas.at(104, 108) {
                openRing(canvas, r: 76, height: 0.6, tone: .steel)
                canvas.puff(PictureCanvas.circle(0, 0, 46), 0.8, edge: 14, tone: .black, low: 0.45)
                spider(canvas, r: 76, height: 0.75, tone: .black)
            }
            crankArm(canvas, from: (104, 108), to: (20, 182), tone: .alu)
            // Power-meter pod standing out beyond the ring, with indicator light.
            canvas.at(150, 58, angle: 0.78) {
                canvas.puff(PictureCanvas.rounded(-52, -28, 104, 56, 18), 1, edge: 14, tone: style.tone, low: 0.55)
                canvas.disk(22, 0, 13, 0.3, tone: .black)
                canvas.disk(22, 0, 8, 1, tone: .white)
            }
        })

    // MARK: Rings and cogs

    private static let chainringRound = Picture(id: "part.chainringRound", group: .drivetrain, colorways: [.alu, .black, .gold],
        side: PictureDrawing(width: 200, height: 200, relief: 0.8) { canvas, style in
            canvas.cog(100, 100, 85, teeth: 34, depth: 13, 0.75, wear: style.wear, tone: style.tone, marker: style.wear > 0.86)
            canvas.disk(100, 100, 81, 0.75, tone: style.tone)
            canvas.stroke(PictureCanvas.circle(100, 100, 74), width: 4, 0.4, tone: style.tone)
            canvas.hole(100, 100, 66)
            for i in 0..<4 {
                let a: Double = Double(i) / 4 * 2 * .pi + .pi / 4
                let x: Double = 100 + cos(a) * 62, y: Double = 100 + sin(a) * 62
                canvas.disk(x, y, 13, 0.9, tone: style.tone)
                canvas.hole(x, y, 5)
            }
        })

    private static let chainringOval = Picture(id: "part.chainringOval", group: .drivetrain, colorways: [.gold, .black, .red],
        side: PictureDrawing(width: 200, height: 200, relief: 0.8) { canvas, style in
            canvas.at(100, 100, angle: -0.6, scaleY: 0.62) {
                canvas.cog(0, 0, 100, teeth: 36, depth: 14, 0.75, wear: style.wear, tone: style.tone, marker: style.wear > 0.86)
                canvas.disk(0, 0, 96, 0.75, tone: style.tone)
                canvas.hole(0, 0, 64)
                for i in 0..<4 {
                    let a: Double = Double(i) / 4 * 2 * .pi
                    canvas.disk(cos(a) * 60, sin(a) * 60, 15, 0.9, tone: style.tone)
                    canvas.hole(cos(a) * 60, sin(a) * 60, 6)
                }
            }
        })

    private static func stackCog(_ canvas: PictureCanvas, r: Double, height: Double, wear: Double, tone: Tone) {
        canvas.cog(0, 0, r, teeth: max(11, Int(r / 3.6)), depth: 10, height, wear: wear, tone: tone, marker: wear > 0.86)
        canvas.disk(0, 0, r - 4, height, tone: tone)
        canvas.stroke(PictureCanvas.circle(0, 0, r - 6), width: 7, 0.25, tone: .calm)
    }

    private static let cassetteClose = Picture(id: "part.cassetteClose", group: .drivetrain, colorways: [.steel, .black, .gold],
        side: PictureDrawing(width: 200, height: 176, relief: 0.8) { canvas, style in
            for i in 0..<6 {
                let n = Double(i)
                canvas.at(42 + n * 23, 88, scaleX: 0.42) {
                    stackCog(canvas, r: 76 - n * 3, height: 0.5 + n * 0.09, wear: style.wear,
                             tone: i % 2 == 0 ? style.tone : .alu)
                }
            }
            canvas.at(157, 88, scaleX: 0.42) {
                canvas.disk(0, 0, 30, 1, tone: .alu)
                canvas.hole(0, 0, 17)
            }
        })

    private static let cassetteWide = Picture(id: "part.cassetteWide", group: .drivetrain, colorways: [.black, .steel, .petrol],
        side: PictureDrawing(width: 200, height: 210, relief: 0.8) { canvas, style in
            let radii: [Double] = [94, 76, 60, 45, 31, 19]
            let xs: [Double] = [46, 75, 103, 130, 155, 178]
            for i in 0..<6 {
                canvas.at(xs[i], 105, scaleX: 0.42) {
                    stackCog(canvas, r: radii[i], height: 0.45 + Double(i) * 0.1, wear: style.wear,
                             tone: i % 2 == 0 ? style.tone : .alu)
                }
            }
            canvas.at(178, 105, scaleX: 0.42) { canvas.hole(0, 0, 9) }
        })

    private static let sprocket = Picture(id: "part.sprocket", group: .drivetrain, colorways: [.steel, .black, .orange],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            canvas.cog(100, 100, 74, teeth: 16, depth: 22, 0.7, wear: style.wear, tone: style.tone, marker: style.wear > 0.86)
            canvas.disk(100, 100, 70, 0.7, tone: style.tone)
            canvas.puff(PictureCanvas.circle(100, 100, 54), 0.9, edge: 10, tone: style.tone, low: 0.5)
            canvas.hole(100, 100, 32)
            for i in 0..<6 {
                canvas.at(100, 100, angle: Double(i) / 6 * 2 * .pi) {
                    canvas.hole(PictureCanvas.rounded(24, -7, 19, 14, 2))
                }
            }
        })

    // MARK: Chain and belt

    private static let chain = Picture(id: "part.chain", group: .drivetrain, colorways: [.steel, .gold, .black],
        side: PictureDrawing(width: 200, height: 200, relief: 0.8) { canvas, style in
            let pins: [(Double, Double)] = [(22, 40), (68, 22), (110, 48), (102, 96), (80, 140), (122, 172), (172, 158)]
            let worn = style.wear > 0.86
            for i in 0..<(pins.count - 1) {
                let a = pins[i], b = pins[i + 1]
                let dx: Double = b.0 - a.0, dy: Double = b.1 - a.1
                let length: Double = (dx * dx + dy * dy).squareRoot()
                let outer = i % 2 == 0
                canvas.at(a.0, a.1, angle: atan2(dy, dx)) {
                    let w: Double = outer ? 21 : 16
                    let tone: Tone = outer ? style.tone : .alu
                    canvas.disk(0, 0, w, outer ? 0.85 : 0.6, tone: tone)
                    canvas.disk(length, 0, w, outer ? 0.85 : 0.6, tone: tone)
                    canvas.box(0, -w * 0.55, length, w * 1.1, outer ? 0.85 : 0.6, tone: tone)
                }
            }
            for pin in pins {
                canvas.disk(pin.0, pin.1, 9, 0.3, tone: .calm)
                canvas.disk(pin.0, pin.1, 6.5, 1 - 0.3 * min(style.wear, 1), tone: .alu, marker: worn)
            }
        })

    private static let belt = Picture(id: "part.belt", group: .drivetrain, colorways: [.black, .petrol, .sand],
        side: PictureDrawing(width: 220, height: 150, relief: 0.85) { canvas, style in
            let worn = style.wear > 0.86
            let depth: Double = 10 - 5 * min(style.wear, 1)
            // Two pulleys.
            canvas.cog(68, 75, 48, teeth: 20, depth: 7, 0.6, tone: .alu)
            canvas.cog(174, 75, 26, teeth: 12, depth: 7, 0.6, tone: .alu)
            canvas.hole(68, 75, 25)
            canvas.hole(174, 75, 11)
            let loop = SVGPath.path("M68 13 L174 35 C198 37 214 55 214 75 C214 95 198 113 174 115 L68 137 C32 137 6 110 6 75 C6 40 32 13 68 13 Z")
            canvas.stroke(loop, width: 13, 0.95, tone: style.tone)
            for i in 0..<7 {
                let t: Double = Double(i) / 7
                let x: Double = 74 + t * 106
                canvas.box(x, 19 + t * 22, 8, depth, radius: 2, 0.9, tone: style.tone, marker: worn)
                canvas.box(x, 131 - t * 22 - depth, 8, depth, radius: 2, 0.9, tone: style.tone, marker: worn)
            }
        })

    // MARK: Shifting

    private static func jockey(_ canvas: PictureCanvas, x: Double, y: Double, r: Double) {
        canvas.cog(x, y, r, teeth: 11, depth: 7, 0.95, tone: .black)
        canvas.disk(x, y, r * 0.55, 0.6, tone: .calm)
        canvas.disk(x, y, r * 0.25, 1, tone: .alu)
    }

    private static let derailleurShort = Picture(id: "part.derailleurShort", group: .drivetrain, colorways: [.black, .alu, .red],
        side: PictureDrawing(width: 200, height: 180, relief: 0.85) { canvas, style in
            canvas.rope(PictureCanvas.line([(58, 30), (132, 72)]), width: 40, 0.8, tone: style.tone)
            canvas.disk(48, 32, 28, 0.9, tone: style.tone)
            canvas.disk(48, 32, 11, 0.3, tone: .alu)
            canvas.rope(PictureCanvas.line([(138, 78), (100, 136)]), width: 24, 0.75, tone: .steel)
            jockey(canvas, x: 144, y: 82, r: 27)
            jockey(canvas, x: 96, y: 140, r: 29)
        })

    private static let derailleurLong = Picture(id: "part.derailleurLong", group: .drivetrain, colorways: [.alu, .black, .gold],
        side: PictureDrawing(width: 160, height: 224, relief: 0.85) { canvas, style in
            canvas.rope(PictureCanvas.line([(34, 22), (100, 56)]), width: 26, 0.8, tone: style.tone)
            canvas.disk(30, 22, 19, 0.9, tone: style.tone)
            canvas.disk(30, 22, 8, 0.3, tone: .calm)
            canvas.polygon([(88, 50), (122, 62), (108, 130), (76, 200), (54, 190), (84, 124)], 0.7, tone: style.tone)
            canvas.hole(PictureCanvas.line([(97, 88), (103, 92), (94, 130), (76, 168), (90, 124)], closed: true))
            jockey(canvas, x: 106, y: 60, r: 25)
            jockey(canvas, x: 62, y: 192, r: 27)
        })

    private static let frontDerailleur = Picture(id: "part.frontDerailleur", group: .drivetrain, colorways: [.alu, .black, .blue],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            // Seat-tube clamp.
            canvas.box(22, 6, 40, 108, radius: 4, 0.5, tone: .calm)
            canvas.box(12, 36, 60, 34, radius: 9, 0.9, tone: style.tone)
            canvas.disk(24, 53, 7, 0.3, tone: .steel)
            // Linkage.
            canvas.rope(PictureCanvas.line([(62, 46), (116, 92)]), width: 20, 0.8, tone: .steel)
            canvas.rope(PictureCanvas.line([(52, 70), (92, 122)]), width: 15, 0.7, tone: .steel)
            // Curved cage.
            canvas.puff(SVGPath.path("M10 156 C50 100 150 92 196 138 L190 186 C140 144 70 148 24 188 Z"), 0.9, edge: 12,
                        tone: style.tone, low: 0.45)
            canvas.hole(SVGPath.path("M40 154 C76 126 134 122 170 146 L168 154 C130 136 80 138 46 164 Z"))
        })

    private static let hubGear = Picture(id: "part.hubGear", group: .drivetrain, colorways: [.alu, .black, .petrol],
        side: PictureDrawing(width: 224, height: 190, relief: 0.85) { canvas, style in
            // Spoke stubs leaving both flanges.
            for x in [54.0, 126.0] {
                for lean in [-18.0, 18.0] {
                    canvas.rope(PictureCanvas.line([(x, 44), (x + lean, 6)]), width: 7, 0.6, tone: .steel)
                    canvas.rope(PictureCanvas.line([(x, 156), (x + lean, 184)]), width: 7, 0.6, tone: .steel)
                }
            }
            canvas.box(4, 92, 214, 16, radius: 3, 0.6, tone: .steel)
            canvas.puff(PictureCanvas.ellipse(54, 100, 13, 66), 0.8, edge: 8, tone: style.tone, low: 0.4)
            canvas.puff(SVGPath.path("M54 58 C70 42 110 42 126 58 L126 142 C110 158 70 158 54 142 Z"), 0.85, edge: 42,
                        tone: style.tone, low: 0.3)
            canvas.puff(PictureCanvas.ellipse(126, 100, 15, 66), 0.95, edge: 8, tone: style.tone, low: 0.5)
            for k in [-48.0, -24.0, 24.0, 48.0] { canvas.disk(126, 100 + k, 4.5, 0.3, tone: .calm) }
            // Axle nuts.
            canvas.box(12, 78, 20, 44, radius: 4, 0.9, tone: .alu)
            canvas.box(202, 82, 16, 36, radius: 4, 0.9, tone: .alu)
            // Sprocket, shift box and cable on the same side.
            canvas.at(154, 100, scaleX: 0.42) {
                canvas.cog(0, 0, 46, teeth: 14, depth: 13, 0.9, tone: .black)
                canvas.disk(0, 0, 30, 0.7, tone: .steel)
            }
            canvas.box(172, 72, 26, 62, radius: 7, 1, tone: .black)
            canvas.rope(SVGPath.path("M186 76 C186 44 190 24 216 10"), width: 11, 0.9, tone: .black)
        })

    private static let shifter = Picture(id: "part.shifter", group: .drivetrain, colorways: [.black, .red, .alu],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            // Cable leaving the pod, behind the bar.
            canvas.rope(SVGPath.path("M140 80 C176 60 184 36 180 8"), width: 9, 0.5, tone: .black)
            // Bar stub with cut end, grip on the left.
            canvas.puff(PictureCanvas.rounded(30, 30, 164, 36, 4), 0.6, edge: 18, tone: .steel, low: 0.25)
            canvas.fill(PictureCanvas.ellipse(192, 48, 6, 17), 0.3, tone: .calm)
            canvas.puff(PictureCanvas.rounded(4, 25, 54, 46, 12), 0.8, edge: 20, tone: .rubber, low: 0.3)
            // Clamp ring with its screw.
            canvas.puff(PictureCanvas.rounded(88, 20, 32, 58, 7), 0.9, edge: 10, tone: .alu, low: 0.45)
            canvas.disk(104, 34, 6, 0.3, tone: .calm)
            // Two separate paddles: a short one to the left, a long one below.
            canvas.rope(PictureCanvas.line([(90, 100), (54, 130)]), width: 13, 0.7, tone: .steel)
            canvas.at(46, 136, angle: -0.5) {
                canvas.puff(PictureCanvas.rounded(-32, -15, 64, 30, 13), 0.9, edge: 10, tone: .black, low: 0.45)
            }
            canvas.rope(PictureCanvas.line([(126, 104), (136, 160)]), width: 13, 0.75, tone: .steel)
            canvas.at(132, 174, angle: -0.12) {
                canvas.puff(PictureCanvas.rounded(-44, -17, 88, 34, 15), 1, edge: 11, tone: .black, low: 0.5)
            }
            // Compact pod under the clamp.
            canvas.puff(SVGPath.path("M74 68 L146 68 Q168 80 160 100 Q146 122 108 118 Q76 114 70 96 Z"), 0.95, edge: 16,
                        tone: style.tone, low: 0.45)
            canvas.disk(128, 92, 10, 0.4, tone: .alu)
        })

    private static let cable = Picture(id: "part.cable", group: .drivetrain, colorways: [.black, .red, .blue],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            canvas.rope(PictureCanvas.circle(88, 112, 72), width: 15, 0.75, tone: style.tone)
            canvas.rope(PictureCanvas.ellipse(98, 108, 66, 58), width: 15, 0.9, tone: style.tone)
            canvas.rope(SVGPath.path("M98 50 C140 40 150 36 164 26"), width: 15, 1, tone: style.tone)
            canvas.rope(PictureCanvas.line([(160, 29), (172, 20)]), width: 21, 1, tone: .alu)
            canvas.stroke(PictureCanvas.line([(172, 20), (194, 6)]), width: 5, 0.8, tone: .steel)
            canvas.disk(192, 8, 8, 1, tone: .alu)
        })
}
