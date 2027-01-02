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
        side: PictureDrawing(width: 220, height: 220, relief: 0.85) { canvas, style in
            // Both round rings pulled apart: the small one up right, the big one on the crank.
            canvas.at(166, 54) {
                openRing(canvas, r: 42, height: 0.8, tone: .steel)
                spider(canvas, r: 42, height: 0.75, tone: .steel)
            }
            canvas.at(82, 128) {
                openRing(canvas, r: 74, height: 0.7, tone: .alu)
                spider(canvas, r: 74, height: 0.8, tone: style.tone)
            }
            crankArm(canvas, from: (82, 128), to: (192, 194), tone: style.tone)
        })

    private static let cranksetTriple = Picture(id: "part.cranksetTriple", group: .drivetrain, colorways: [.black, .red, .blue],
        side: PictureDrawing(width: 210, height: 200, relief: 0.85) { canvas, style in
            // Three separate toothed rings seen from the front, one inside the other.
            canvas.at(92, 92) {
                openRing(canvas, r: 84, height: 0.6, tone: .steel)
                openRing(canvas, r: 58, height: 0.8, tone: style.tone)
                openRing(canvas, r: 32, height: 0.95, tone: .alu)
                for i in 0..<3 {
                    let a = Double(i) / 3 * 2 * .pi - 0.4
                    canvas.rope(PictureCanvas.line([(0, 0), (cos(a) * 70, sin(a) * 70)]), width: 11, 0.9, tone: .black)
                }
            }
            crankArm(canvas, from: (92, 92), to: (178, 182), tone: style.tone)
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
            // Dashed true circle behind: the ring is visibly not round.
            canvas.stroke(PictureCanvas.circle(100, 100, 92), width: 4, 0.4, tone: .calm, dash: [8, 10])
            canvas.at(100, 100, scaleY: 0.6) {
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
        side: PictureDrawing(width: 200, height: 160, relief: 0.85) { canvas, style in
            // Stubby cage: both pulleys almost touching, right under the body.
            canvas.rope(PictureCanvas.line([(46, 36), (124, 60)]), width: 48, 0.8, tone: style.tone)
            canvas.disk(44, 36, 32, 0.9, tone: style.tone)
            canvas.disk(44, 36, 12, 0.3, tone: .alu)
            canvas.rope(PictureCanvas.line([(142, 70), (112, 114)]), width: 30, 0.75, tone: .steel)
            jockey(canvas, x: 148, y: 68, r: 31)
            jockey(canvas, x: 108, y: 120, r: 31)
        })

    private static let derailleurLong = Picture(id: "part.derailleurLong", group: .drivetrain, colorways: [.alu, .black, .gold],
        side: PictureDrawing(width: 130, height: 260, relief: 0.85) { canvas, style in
            // Very long cage: the lower pulley hangs far below the upper one.
            canvas.rope(PictureCanvas.line([(28, 18), (78, 48)]), width: 22, 0.8, tone: style.tone)
            canvas.disk(24, 18, 17, 0.9, tone: style.tone)
            canvas.disk(24, 18, 7, 0.3, tone: .calm)
            canvas.polygon([(70, 50), (108, 54), (66, 232), (36, 224)], 0.7, tone: style.tone)
            canvas.hole(PictureCanvas.line([(79, 88), (89, 90), (65, 196), (57, 194)], closed: true))
            jockey(canvas, x: 90, y: 54, r: 25)
            jockey(canvas, x: 50, y: 230, r: 27)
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

    /// Seen along the axle: spoked flange, fat round shell, small sprocket in front, shift cable.
    private static let hubGear = Picture(id: "part.hubGear", group: .drivetrain, colorways: [.alu, .black, .petrol],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            for i in 0..<10 {
                let a: Double = Double(i) / 10 * 2 * .pi
                let b: Double = a + 0.55
                canvas.rope(PictureCanvas.line([(100 + cos(a) * 70, 100 + sin(a) * 70),
                                                (100 + cos(b) * 99, 100 + sin(b) * 99)]), width: 7, 0.6, tone: .steel)
            }
            canvas.puff(PictureCanvas.circle(100, 100, 82), 0.65, edge: 10, tone: style.tone, low: 0.35)
            for i in 0..<10 {
                let a: Double = Double(i) / 10 * 2 * .pi
                canvas.disk(100 + cos(a) * 71, 100 + sin(a) * 71, 6, 0.3, tone: .calm)
            }
            canvas.puff(PictureCanvas.circle(100, 100, 60), 0.85, edge: 34, tone: style.tone, low: 0.35)
            canvas.cog(100, 100, 28, teeth: 14, depth: 10, 0.95, tone: .black)
            canvas.disk(100, 100, 19, 0.8, tone: .steel)
            canvas.rope(SVGPath.path("M100 100C150 108 188 80 186 6"), width: 11, 1, tone: .black)
            canvas.disk(100, 100, 12, 1, tone: .alu)
            canvas.disk(100, 100, 5, 0.5, tone: .calm)
        })

    private static let shifter = Picture(id: "part.shifter", group: .drivetrain, colorways: [.black, .red, .alu],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85) { canvas, style in
            // Flat bar trigger shifter: grip and bar on top, housing below, two thumb paddles and the cable.
            canvas.puff(PictureCanvas.rounded(4, 26, 192, 28, 6), 0.55, edge: 14, tone: .steel, low: 0.25)
            canvas.puff(PictureCanvas.rounded(2, 16, 70, 48, 14), 0.8, edge: 18, tone: .rubber, low: 0.3)
            for i in 0..<4 {
                canvas.stroke(PictureCanvas.line([(16 + Double(i) * 14, 18), (16 + Double(i) * 14, 62)]), width: 5, 0.4, tone: .black)
            }
            canvas.rope(SVGPath.path("M158 82C196 82 190 40 196 4"), width: 10, 0.6, tone: .black)
            canvas.puff(PictureCanvas.rounded(98, 22, 30, 40, 6), 0.9, edge: 8, tone: .alu, low: 0.5)
            canvas.puff(SVGPath.path("M84 52L150 52Q170 70 158 98L112 112Q80 104 84 52Z"), 0.85, edge: 18, tone: style.tone, low: 0.4)
            canvas.rope(SVGPath.path("M108 96L70 150"), width: 18, 0.8, tone: .alu)
            canvas.rope(SVGPath.path("M74 146L34 156"), width: 36, 1, tone: .black)
            canvas.rope(SVGPath.path("M142 100L142 168"), width: 18, 0.8, tone: .alu)
            canvas.rope(SVGPath.path("M140 172L108 190"), width: 30, 1, tone: style.tone)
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
