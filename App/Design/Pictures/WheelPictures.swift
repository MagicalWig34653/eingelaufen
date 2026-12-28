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

    /// Black deep section rim with two red decal arcs, long spokes and a thin tyre.
    private static let deep = wheel("part.wheelDeep", [.red, .white, .petrol]) { canvas, style in
        spokes(canvas, count: 16, outer: 120, width: 6, lean: 0)
        ring(canvas, radius: 147, width: 68, tone: .black)
        for middle in [-Double.pi / 2, Double.pi / 2] {
            canvas.stroke(arc(200, 200, 147, middle - 0.95, middle + 0.95), width: 24, 0.95, tone: style.tone)
        }
        ring(canvas, radius: 185, width: 12, tone: .rubber)
        axle(canvas, radius: 24)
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

    /// Thin straight spokes; the inner rim edge is a sine wave with seven waves.
    private static let wavy = wheel("part.wheelWavy", [.plum, .orange, .white]) { canvas, style in
        spokes(canvas, count: 14, outer: 152, width: 6, lean: 0)
        var outer: [(Double, Double)] = [], inner: [(Double, Double)] = []
        for i in 0...180 {
            let a: Double = Double(i) / 180 * 2 * .pi
            let r: Double = 132 + 16 * cos(a * 7)
            outer.append((200 + cos(-a) * 175, 200 + sin(-a) * 175))
            inner.append((200 + cos(a) * r, 200 + sin(a) * r))
        }
        // Opposite winding of the two edges leaves the middle open.
        let band = CGMutablePath()
        band.addPath(PictureCanvas.line(outer, closed: true))
        band.addPath(PictureCanvas.line(inner, closed: true))
        canvas.fill(band, 0.75, tone: .black)
        canvas.stroke(PictureCanvas.line(inner, closed: true), width: 9, 0.95, tone: style.tone)
        ring(canvas, radius: 174, width: 4, tone: .alu)
        ring(canvas, radius: 185, width: 16, tone: .rubber)
        axle(canvas, radius: 26)
    }

    /// Smooth tread with fine side knobs, wide tan sidewall and wide dark rim.
    private static let gravel = wheel("part.wheelGravel", [.gum, .sand, .orange]) { canvas, style in
        spokes(canvas, count: 18, outer: 105, width: 7, lean: 0.25)
        ring(canvas, radius: 116, width: 32, tone: .calm)
        ring(canvas, radius: 151, width: 40, tone: style.tone)
        ring(canvas, radius: 177, width: 18, tone: .rubber)
        for i in 0..<72 {
            let a: Double = Double(i) / 72 * 2 * .pi
            canvas.disk(200 + cos(a) * 187, 200 + sin(a) * 187, 3.6, 1, tone: .rubber)
            canvas.disk(200 + cos(a + 0.043) * 173, 200 + sin(a + 0.043) * 173, 4.5, 1, tone: .rubber)
        }
        axle(canvas, radius: 28)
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
        canvas.rope(SVGPath.path("M135 240C160 225 154 205 156 188C60 165 60 20 200 20C340 20 340 165 244 188C246 205 240 225 265 240"),
                    width: 32, 0.8, tone: .rubber)
        beads(canvas, x: 133, y: 243)
        // Box rim whose wall tips curl inwards over the bead.
        canvas.puff(SVGPath.path("M55 180L124 180Q146 182 142 202Q138 220 120 213L105 213L105 270L295 270L295 213L280 213Q262 220 258 202Q254 182 276 180L345 180L345 350Q345 385 310 385L90 385Q55 385 55 350Z"),
                    0.9, edge: 16, tone: style.tone, low: 0.4)
        chamber(canvas)
    }

    private static let rimHookless = wheel("part.rimHookless", [.alu, .gold, .petrol]) { canvas, style in
        canvas.rope(SVGPath.path("M135 244L135 175C135 160 25 165 25 100C25 45 100 20 200 20C300 20 375 45 375 100C375 165 265 160 265 175L265 244"),
                    width: 32, 0.8, tone: .rubber)
        beads(canvas, x: 134, y: 246)
        // Same box rim with straight walls and flat tips.
        canvas.puff(SVGPath.path("M55 180L112 180L112 270L288 270L288 180L345 180L345 350Q345 385 310 385L90 385Q55 385 55 350Z"),
                    0.9, edge: 16, tone: style.tone, low: 0.4)
        chamber(canvas)
    }

    private static let rimTubular = wheel("part.rimTubular", [.gum, .white, .red]) { canvas, style in
        canvas.puff(SVGPath.path("M55 215Q200 335 345 215L345 350Q345 385 310 385L90 385Q55 385 55 350Z"),
                    0.9, edge: 16, tone: .alu, low: 0.4)
        chamber(canvas)
        canvas.stroke(SVGPath.path("M80 236Q200 318 320 236"), width: 14, 0.6, tone: .mustard)
        // Closed round tyre: tread, casing and inner tube.
        canvas.rope(PictureCanvas.circle(200, 145, 108), width: 40, 0.95, tone: .rubber)
        canvas.rope(PictureCanvas.circle(200, 145, 83), width: 16, 0.8, tone: style.tone)
        canvas.rope(PictureCanvas.circle(200, 145, 52), width: 18, 0.8, tone: .black)
        for x in [175.0, 200, 225] {
            canvas.stroke(PictureCanvas.line([(x - 8, 244), (x + 8, 262)]), width: 7, 1, tone: .white)
        }
    }

    /// Side view: waisted shell, two round flanges seen slightly in perspective, thin axle ends.
    private static let hub = wheel("part.hub", [.black, .red, .gold]) { canvas, style in
        canvas.box(5, 187, 390, 26, radius: 8, 0.6, tone: .steel)
        canvas.box(32, 172, 30, 56, radius: 8, 0.8, tone: .alu)
        flange(canvas, x: 112)
        canvas.puff(SVGPath.path("M112 130C150 135 150 170 205 170C260 170 250 135 290 130L290 270C250 265 260 230 205 230C150 230 150 265 112 270Z"),
                    0.8, edge: 24, tone: style.tone, low: 0.4)
        flange(canvas, x: 290)
        canvas.box(290, 182, 70, 36, radius: 8, 0.95, tone: .alu)
        canvas.box(352, 172, 30, 56, radius: 8, 1, tone: .alu)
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

    private static func arc(_ x: Double, _ y: Double, _ r: Double, _ from: Double, _ to: Double) -> CGPath {
        var points: [(Double, Double)] = []
        for i in 0...40 {
            let a: Double = from + (to - from) * Double(i) / 40
            points.append((x + cos(a) * r, y + sin(a) * r))
        }
        return PictureCanvas.line(points)
    }

    private static func beads(_ canvas: PictureCanvas, x: Double, y: Double) {
        canvas.disk(x, y, 21, 0.95, tone: .black)
        canvas.disk(400 - x, y, 21, 0.95, tone: .black)
    }

    private static func chamber(_ canvas: PictureCanvas) {
        canvas.hole(PictureCanvas.rounded(105, 305, 190, 48, 20))
    }

    private static func flange(_ canvas: PictureCanvas, x: Double) {
        canvas.fill(PictureCanvas.ellipse(x - 14, 200, 46, 128), 0.6, tone: .steel)
        canvas.puff(PictureCanvas.ellipse(x, 200, 46, 128), 0.95, edge: 12, tone: .alu, low: 0.6)
        for i in 0..<8 {
            let a: Double = (Double(i) + 0.5) / 8 * 2 * .pi
            canvas.hole(PictureCanvas.ellipse(x + cos(a) * 30, 200 + sin(a) * 100, 9, 14))
        }
        canvas.fill(PictureCanvas.ellipse(x, 200, 19, 56), 0.7, tone: .steel)
    }
}
