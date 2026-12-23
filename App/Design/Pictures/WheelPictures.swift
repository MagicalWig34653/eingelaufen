import CoreGraphics

enum WheelPictures {
    static let all: [Picture] = [
        shallow, mid, deep, disc, triSpoke, fiveSpoke, wavy, gravel, mountain, brakeTrack, dynamo,
        rimHooked, rimHookless, rimTubular, hub,
    ]

    private static func wheel(_ id: String, _ colorways: [Tone],
                              _ draw: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void) -> Picture {
        Picture(id: id, group: .wheels, colorways: colorways,
                side: PictureDrawing(width: 400, height: 400, relief: 0.75, draw: draw))
    }

    // MARK: Wheels

    private static let shallow = wheel("part.wheelShallow", [.steel, .red, .gold]) { canvas, style in
        spokes(canvas, count: 24, outer: 168, width: 7, lean: 0.3)
        ring(canvas, radius: 167, width: 14, tone: style.tone)
        ring(canvas, radius: 182, width: 17, tone: .rubber)
        axle(canvas, radius: 24)
    }

    private static let mid = wheel("part.wheelMid", [.petrol, .red, .white]) { canvas, style in
        spokes(canvas, count: 14, outer: 135, width: 9, lean: 0.12)
        ring(canvas, radius: 148, width: 42, tone: style.tone)
        ring(canvas, radius: 179, width: 22, tone: .rubber)
        axle(canvas, radius: 28)
    }

    private static let deep = wheel("part.wheelDeep", [.red, .white, .petrol]) { canvas, style in
        spokes(canvas, count: 7, outer: 90, width: 12, lean: 0)
        ring(canvas, radius: 125, width: 90, tone: style.tone)
        ring(canvas, radius: 179, width: 22, tone: .rubber)
        axle(canvas, radius: 28)
    }

    private static let disc = wheel("part.wheelDisc", [.white, .blue, .red]) { canvas, style in
        canvas.puff(PictureCanvas.circle(200, 200, 172), 0.75, edge: 40, tone: style.tone, low: 0.4)
        ring(canvas, radius: 179, width: 22, tone: .rubber)
        canvas.hole(200, 80, 24)
        axle(canvas, radius: 34)
    }

    private static let triSpoke = wheel("part.wheelTriSpoke", [.black, .red, .white]) { canvas, style in
        ring(canvas, radius: 155, width: 30, tone: style.tone)
        for i in 0..<3 {
            let a: Double = Double(i) * 2 * .pi / 3 - .pi / 2
            canvas.at(200, 200, angle: a) {
                canvas.puff(PictureCanvas.line([(0, -52), (80, -24), (148, -38), (148, 38), (80, 24), (0, 52)], closed: true),
                            0.85, edge: 18, tone: style.tone, low: 0.45)
            }
        }
        ring(canvas, radius: 179, width: 22, tone: .rubber)
        axle(canvas, radius: 32)
    }

    private static let fiveSpoke = wheel("part.wheelFiveSpoke", [.gold, .white, .petrol]) { canvas, style in
        ring(canvas, radius: 163, width: 18, tone: style.tone)
        for i in 0..<5 {
            let a: Double = Double(i) * 2 * .pi / 5 - .pi / 2
            canvas.at(200, 200, angle: a) {
                canvas.puff(PictureCanvas.line([(20, -22), (160, -13), (160, 13), (20, 22)], closed: true),
                            0.9, edge: 12, tone: style.tone, low: 0.5)
            }
        }
        ring(canvas, radius: 180, width: 20, tone: .rubber)
        canvas.disk(200, 200, 50, 0.85, tone: style.tone)
        axle(canvas, radius: 24)
    }

    private static let wavy = wheel("part.wheelWavy", [.plum, .orange, .white]) { canvas, style in
        canvas.disk(200, 200, 172, 0.8, tone: style.tone)
        var points: [(Double, Double)] = []
        for i in 0..<144 {
            let a: Double = Double(i) / 144 * 2 * .pi
            let r: Double = 122 + 30 * cos(a * 7)
            points.append((200 + cos(a) * r, 200 + sin(a) * r))
        }
        canvas.hole(PictureCanvas.line(points, closed: true))
        spokes(canvas, count: 14, outer: 140, width: 7, lean: 0)
        ring(canvas, radius: 181, width: 20, tone: .rubber)
        axle(canvas, radius: 28)
    }

    private static let gravel = wheel("part.wheelGravel", [.sand, .olive, .orange]) { canvas, style in
        spokes(canvas, count: 18, outer: 118, width: 8, lean: 0.25)
        ring(canvas, radius: 127, width: 28, tone: .alu)
        ring(canvas, radius: 164, width: 48, tone: .rubber)
        ring(canvas, radius: 146, width: 14, tone: style.tone)
        for i in 0..<44 {
            let a: Double = Double(i) / 44 * 2 * .pi
            canvas.disk(200 + cos(a) * 188, 200 + sin(a) * 188, 7, 1, tone: .rubber)
        }
        axle(canvas, radius: 30)
    }

    private static let mountain = wheel("part.wheelMountain", [.orange, .green, .red]) { canvas, style in
        spokes(canvas, count: 16, outer: 112, width: 8, lean: 0.35)
        ring(canvas, radius: 122, width: 24, tone: style.tone)
        ring(canvas, radius: 156, width: 46, tone: .rubber)
        for i in 0..<16 {
            let a: Double = Double(i) / 16 * 2 * .pi
            canvas.at(200, 200, angle: a) {
                canvas.box(170, -20, 29, 40, radius: 4, 1, tone: .rubber)
            }
        }
        ring(canvas, radius: 66, width: 26, tone: .alu)
        for i in 0..<6 {
            let a: Double = Double(i) / 6 * 2 * .pi
            canvas.stroke(PictureCanvas.line([(200, 200), (200 + cos(a) * 62, 200 + sin(a) * 62)]),
                          width: 14, 0.75, tone: .alu)
        }
        axle(canvas, radius: 28)
    }

    private static let brakeTrack = wheel("part.wheelBrakeTrack", [.black, .red, .petrol]) { canvas, style in
        for i in 0..<8 {
            let a: Double = Double(i) / 8 * 2 * .pi
            for side in [-0.08, 0.08] {
                canvas.stroke(PictureCanvas.line([(200 + cos(a) * 20, 200 + sin(a) * 20),
                                                  (200 + cos(a + side) * 135, 200 + sin(a + side) * 135)]),
                              width: 7, 0.7, tone: .steel)
            }
        }
        ring(canvas, radius: 137, width: 18, tone: style.tone)
        canvas.rope(PictureCanvas.circle(200, 200, 160), width: 30, 0.65, tone: .white, low: 0.55)
        canvas.stroke(PictureCanvas.circle(200, 200, 160), width: 5, 0.45, tone: .alu)
        ring(canvas, radius: 184, width: 18, tone: .rubber)
        axle(canvas, radius: 26)
    }

    private static let dynamo = wheel("part.wheelDynamo", [.blue, .mustard, .red]) { canvas, style in
        spokes(canvas, count: 18, outer: 168, width: 7, lean: 0.25)
        ring(canvas, radius: 167, width: 16, tone: .alu)
        ring(canvas, radius: 182, width: 18, tone: .rubber)
        canvas.puff(PictureCanvas.circle(200, 200, 72), 0.9, edge: 26, tone: style.tone, low: 0.4)
        canvas.box(244, 214, 50, 40, radius: 8, 1, tone: .black)
        canvas.rope(SVGPath.path("M290 236C350 250 350 150 300 112"), width: 13, 1, tone: .black)
        canvas.puff(PictureCanvas.rounded(252, 66, 80, 60, 26), 1, edge: 14, tone: .black)
        canvas.disk(268, 96, 18, 0.7, tone: .white)
        axle(canvas, radius: 26)
    }

    // MARK: Rim cross sections

    private static let rimHooked = wheel("part.rimHooked", [.steel, .red, .blue]) { canvas, style in
        canvas.rope(SVGPath.path("M135 220C172 200 178 172 165 152C55 130 55 25 200 25C345 25 345 130 235 152C222 172 228 200 265 220"),
                    width: 30, 0.8, tone: .rubber)
        canvas.disk(135, 220, 20, 0.95, tone: .black)
        canvas.disk(265, 220, 20, 0.95, tone: .black)
        canvas.puff(SVGPath.path("M75 145L162 145L162 188L118 188L118 248L282 248L282 188L238 188L238 145L325 145L325 265L200 385L75 265Z"),
                    0.9, edge: 18, tone: style.tone, low: 0.4)
    }

    private static let rimHookless = wheel("part.rimHookless", [.alu, .gold, .petrol]) { canvas, style in
        canvas.rope(SVGPath.path("M100 225L100 160C0 130 30 40 200 40C370 40 400 130 300 160L300 225"),
                    width: 32, 0.8, tone: .rubber)
        canvas.disk(103, 228, 21, 0.95, tone: .black)
        canvas.disk(297, 228, 21, 0.95, tone: .black)
        canvas.puff(SVGPath.path("M35 170L80 170L80 252L320 252L320 170L365 170L365 345Q365 370 340 370L60 370Q35 370 35 345Z"),
                    0.9, edge: 18, tone: style.tone, low: 0.4)
        canvas.hole(PictureCanvas.rounded(75, 285, 250, 50, 20))
    }

    private static let rimTubular = wheel("part.rimTubular", [.gum, .white, .red]) { canvas, style in
        canvas.puff(SVGPath.path("M55 230Q200 345 345 230L330 285L225 390L175 390L70 285Z"), 0.85, edge: 18,
                    tone: .alu, low: 0.4)
        canvas.stroke(SVGPath.path("M95 254Q200 322 305 254"), width: 16, 0.6, tone: .mustard)
        canvas.rope(PictureCanvas.circle(200, 148, 120), width: 34, 0.95, tone: style.tone)
        canvas.rope(PictureCanvas.circle(200, 148, 74), width: 18, 0.8, tone: .black)
        canvas.stroke(SVGPath.path("M150 257Q200 278 250 257"), width: 24, 1, tone: .black)
        for x in [170.0, 200, 230] {
            canvas.stroke(PictureCanvas.line([(x - 9, 258), (x + 9, 276)]), width: 7, 0.5, tone: .white)
        }
    }

    private static let hub = wheel("part.hub", [.black, .red, .gold]) { canvas, style in
        canvas.box(8, 184, 384, 32, radius: 8, 0.6, tone: .steel)
        canvas.box(30, 168, 36, 64, radius: 8, 0.8, tone: .alu)
        canvas.box(334, 168, 36, 64, radius: 8, 0.8, tone: .alu)
        canvas.puff(SVGPath.path("M110 130Q150 178 200 178Q250 178 290 130L290 270Q250 222 200 222Q150 222 110 270Z"),
                    0.8, edge: 20, tone: style.tone, low: 0.4)
        for x in [88.0, 312] {
            canvas.puff(PictureCanvas.rounded(x - 26, 55, 52, 290, 24), 0.95, edge: 16, tone: style.tone, low: 0.4)
            for y in [88.0, 138, 262, 312] { canvas.hole(x, y, 13) }
        }
    }

    // MARK: Helpers

    private static func ring(_ canvas: PictureCanvas, radius: Double, width: Double, tone: Tone) {
        canvas.rope(PictureCanvas.circle(200, 200, radius), width: width, 0.9, tone: tone)
    }

    private static func spokes(_ canvas: PictureCanvas, count: Int, outer: Double, width: Double, lean: Double) {
        for i in 0..<count {
            let a: Double = Double(i) / Double(count) * 2 * .pi
            let k: Double = i % 2 == 1 ? lean : -lean
            canvas.stroke(PictureCanvas.line([(200 + cos(a + k) * 20, 200 + sin(a + k) * 20),
                                              (200 + cos(a) * outer, 200 + sin(a) * outer)]),
                          width: width, 0.7, tone: .steel)
        }
    }

    private static func axle(_ canvas: PictureCanvas, radius: Double) {
        canvas.disk(200, 200, radius, 0.95, tone: .alu)
        canvas.disk(200, 200, radius * 0.4, 0.45, tone: .steel)
    }
}
