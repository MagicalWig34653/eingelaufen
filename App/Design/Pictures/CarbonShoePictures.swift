import CoreGraphics

/// Futuristic carbon racing shoes: side view (toe right) and view from below.
/// Soles lie flat with the toe right, except the two upright ones (cutout, frame).
enum CarbonShoePictures {
    static let all: [Picture] = [cutoutPlate, carbonFrame, splitToe, rocker, bevelHeel, flareHeel, twoStage, airHeel]

    private static func shoe(_ id: String, _ colorways: [Tone],
                             side: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void,
                             sole: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void,
                             upright: Bool = false) -> Picture {
        Picture(id: id, group: .carbonShoes, colorways: colorways,
                side: PictureDrawing(width: 1040, height: 600, material: .foam, draw: side),
                sole: PictureDrawing(width: upright ? 460 : 1000, height: upright ? 1000 : 460, material: .foam,
                                     draw: sole))
    }

    private static let cutoutPlate = shoe("shoe.cutoutPlate", [.orange, .petrol, .white],
                                          side: { cutoutSide($0, $1) }, sole: { cutoutSole($0, $1) },
                                          upright: true)
    private static let carbonFrame = shoe("shoe.carbonFrame", [.mustard, .red, .blue],
                                          side: { frameSide($0, $1) }, sole: { frameSole($0, $1) },
                                          upright: true)
    private static let splitToe = shoe("shoe.splitToe", [.plum, .green, .blue],
                                       side: { splitSide($0, $1) }, sole: { splitSole($0, $1) })
    private static let rocker = shoe("shoe.rocker", [.red, .white, .petrol],
                                     side: { rockerSide($0, $1) }, sole: { rockerSole($0, $1) })
    private static let bevelHeel = shoe("shoe.bevelHeel", [.blue, .orange, .sand],
                                        side: { bevelSide($0, $1) }, sole: { bevelSole($0, $1) })
    private static let flareHeel = shoe("shoe.flareHeel", [.green, .mustard, .blue],
                                        side: { flareSide($0, $1) }, sole: { flareSole($0, $1) })
    private static let twoStage = shoe("shoe.twoStage", [.plum, .orange, .alu],
                                       side: { stageSide($0, $1) }, sole: { stageSole($0, $1) })
    private static let airHeel = shoe("shoe.airHeel", [.petrol, .red, .mustard],
                                      side: { airSide($0, $1) }, sole: { airSole($0, $1) })

    // MARK: Side parts

    /// Closed strip between two curves over x0...x1.
    private static func band(_ x0: Double, _ x1: Double, top: (Double) -> Double, bottom: (Double) -> Double) -> CGPath {
        let steps = 48
        var points: [(Double, Double)] = []
        for i in 0...steps {
            let x = x0 + (x1 - x0) * Double(i) / Double(steps)
            points.append((x, top(x)))
        }
        for i in stride(from: steps, through: 0, by: -1) {
            let x = x0 + (x1 - x0) * Double(i) / Double(steps)
            points.append((x, bottom(x)))
        }
        return PictureCanvas.line(points, closed: true)
    }

    /// Low racing upper standing on the footbed `foot`, bent by `lift`.
    private static func upper(_ canvas: PictureCanvas, _ style: PictureStyle, foot: Double,
                              lift: (Double) -> Double = { _ in 0 }) {
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: foot + y + lift(x)) }
        let path = CGMutablePath()
        path.move(to: p(150, 6))
        path.addCurve(to: p(170, -230), control1: p(132, -80), control2: p(138, -170))
        path.addCurve(to: p(248, -222), control1: p(180, -264), control2: p(222, -262))
        path.addCurve(to: p(420, -210), control1: p(290, -165), control2: p(370, -165))
        path.addCurve(to: p(505, -218), control1: p(442, -248), control2: p(484, -244))
        path.addCurve(to: p(740, -100), control1: p(575, -150), control2: p(650, -116))
        path.addCurve(to: p(948, 6), control1: p(860, -84), control2: p(945, -52))
        for i in 1...16 {
            let x = 948 - 798 * Double(i) / 16
            path.addLine(to: p(x, 6))
        }
        path.closeSubpath()
        canvas.puff(path, 0.74, edge: 60, tone: style.tone)
        canvas.clip(path) {
            let heel = CGMutablePath()
            heel.move(to: p(120, 10))
            heel.addCurve(to: p(180, -250), control1: p(100, -100), control2: p(130, -220))
            heel.addCurve(to: p(285, 10), control1: p(235, -170), control2: p(285, -90))
            heel.closeSubpath()
            canvas.puff(heel, 0.86, edge: 26, tone: .calm, low: 0.6)
            canvas.rope(PictureCanvas.line([(330, foot - 40 + lift(330)), (540, foot - 80 + lift(540)),
                                            (900, foot - 22 + lift(900))]), width: 26, 0.95, tone: .white, low: 0.6)
        }
        for i in 0..<5 {
            let x = 505 + Double(i) * 47, y = foot - 205 + Double(i) * 27 + lift(x)
            canvas.rope(PictureCanvas.line([(x - 8, y - 8), (x + 30, y + 40)]), width: 22, 1, tone: .white, low: 0.6)
        }
    }

    /// Carbon surface: dark body with a woven pattern.
    private static func carbon(_ canvas: PictureCanvas, _ path: CGPath, _ height: Double) {
        canvas.fill(path, height, tone: .black)
        canvas.clip(path) {
            for i in -26..<34 {
                let x = Double(i) * 42
                canvas.stroke(PictureCanvas.line([(x, 0), (x + 1000, 1000)]), width: 12, height + 0.12, tone: .calm)
            }
        }
    }

    /// Outsole pads under the bottom curve; flatter with wear.
    private static func pads(_ canvas: PictureCanvas, _ style: PictureStyle, _ x0: Double, _ x1: Double,
                             bottom: (Double) -> Double) {
        let count = max(1, Int((x1 - x0) / 74))
        let step = (x1 - x0) / Double(count)
        let depth = 26 * (1 - 0.6 * min(style.wear, 1))
        for i in 0..<count {
            let a = x0 + step * Double(i) + 6, b = a + step - 16
            canvas.lug([(a, bottom(a) - 8), (b, bottom(b) - 8), (b - 8, bottom(b) + depth), (a + 8, bottom(a) + depth)],
                       base: 0.55, wear: style.wear, tone: .rubber)
        }
    }

    // MARK: Sides

    private static func cutoutSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let top: (Double) -> Double = { _ in 385 }
        let bottom: (Double) -> Double = { x in
            x > 700 ? 545 - (x - 700) * (x - 700) * 0.0013 : x < 230 ? 545 - (230 - x) * 0.5 : 545
        }
        pads(canvas, style, 190, 800, bottom: bottom)
        canvas.puff(band(130, 975, top: top, bottom: bottom), 0.95, edge: 34, tone: .foam, low: 0.45)
        let window = SVGPath.path("M300 462C340 400 640 398 752 440C770 500 700 522 560 522C420 522 320 520 300 462Z")
        canvas.hole(window)
        canvas.clip(window) {
            let plate = SVGPath.path("M270 420C420 440 480 525 620 515C690 508 730 470 790 455")
            canvas.stroke(plate, width: 44, 0.9, tone: .black)
            canvas.stroke(plate, width: 12, 1, tone: .alu)
        }
        upper(canvas, style, foot: 385)
    }

    private static func frameSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { x in
            if x < 220 { return 540 - (220 - x) * (220 - x) * 0.008 }
            return x > 720 ? 540 - (x - 720) * (x - 720) * 0.0018 : 540
        }
        pads(canvas, style, 230, 820, bottom: bottom)
        canvas.puff(band(150, 975, top: { _ in 385 }, bottom: bottom), 0.9, edge: 26, tone: .foam, low: 0.45)
        upper(canvas, style, foot: 385)
        // One continuous carbon rim along the sole edge, curving up around the heel.
        let rim = SVGPath.path("M190 205C125 250 105 350 112 430C120 505 165 520 260 520L720 520C830 520 920 475 968 405")
        canvas.rope(rim, width: 62, 1, tone: .black, low: 0.55)
        canvas.stroke(rim, width: 10, 1, tone: .alu)
    }

    private static func splitSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { x in
            x > 820 ? 575 - (x - 820) * 0.08 : x < 240 ? 575 - (240 - x) * 0.6 : 575
        }
        pads(canvas, style, 200, 880, bottom: bottom)
        canvas.puff(band(135, 1025, top: { _ in 385 }, bottom: bottom), 0.95, edge: 26, tone: .foam, low: 0.45)
        // Solid midsole, forked at the toe into two plate tips.
        let gap = SVGPath.path("M570 474L1040 416L1040 534Z")
        canvas.stroke(gap, width: 34, 1, tone: .black)
        canvas.hole(gap)
        upper(canvas, style, foot: 385)
    }

    private static func rockerSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let lift: (Double) -> Double = { x in -(x - 530) * (x - 530) * 0.00092 }
        let top: (Double) -> Double = { x in 410 + lift(x) }
        let bottom: (Double) -> Double = { x in
            565 - (x - 530) * (x - 530) * 0.00112
        }
        pads(canvas, style, 330, 730, bottom: bottom)
        canvas.puff(band(110, 990, top: top, bottom: bottom), 0.95, edge: 34, tone: .foam, low: 0.45)
        canvas.rope(band(170, 930, top: { x in 468 + lift(x) }, bottom: { x in 478 + lift(x) }), width: 18, 1,
                    tone: .black, low: 0.6)
        upper(canvas, style, foot: 410, lift: lift)
    }

    private static func bevelSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { x in
            if x < 450 { return 560 - (450 - x) * 0.54 }
            return x > 760 ? 560 - (x - 760) * (x - 760) * 0.002 : 560
        }
        pads(canvas, style, 460, 820, bottom: bottom)
        canvas.puff(band(145, 975, top: { _ in 380 }, bottom: bottom), 0.95, edge: 30, tone: .foam, low: 0.45)
        upper(canvas, style, foot: 380)
        canvas.rope(PictureCanvas.line([(160, 392), (450, 548)]), width: 34, 1, tone: .black, low: 0.55)
        canvas.rope(PictureCanvas.line([(450, 510), (700, 480), (950, 420)]), width: 24, 1, tone: .black, low: 0.55)
    }

    private static func flareSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { x in x > 740 ? 560 - (x - 740) * (x - 740) * 0.0019 : 560 }
        pads(canvas, style, 180, 800, bottom: bottom)
        // Thick foam wedge sticking out far behind the upper.
        let wedge = SVGPath.path("M25 365C90 345 210 375 320 395L985 395L985 445C940 515 850 560 740 562L230 562C130 555 50 470 25 365Z")
        canvas.puff(wedge, 0.95, edge: 34, tone: .foam, low: 0.45)
        canvas.at(135, 0, scaleX: 0.87) { upper(canvas, style, foot: 400) }
    }

    private static func stageSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { x in x > 740 ? 575 - (x - 740) * (x - 740) * 0.0017 : 575 }
        pads(canvas, style, 230, 840, bottom: bottom)
        canvas.puff(band(200, 900, top: { _ in 488 }, bottom: bottom), 0.92, edge: 24, tone: style.tone, low: 0.45)
        canvas.puff(band(130, 985, top: { _ in 330 }, bottom: { x in x > 800 ? 420 - (x - 800) * 0.2 : 420 }), 0.95,
                    edge: 28, tone: .foam, low: 0.45)
        for x in [300.0, 690] {
            canvas.rope(PictureCanvas.line([(x, 418), (x + 50, 492)]), width: 44, 0.9, tone: .black, low: 0.5)
        }
        canvas.rope(PictureCanvas.line([(150, 420), (940, 395)]), width: 20, 1, tone: .black, low: 0.55)
        upper(canvas, style, foot: 330)
    }

    private static func airSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { x in x > 720 ? 560 - (x - 720) * (x - 720) * 0.0015 : 560 }
        pads(canvas, style, 110, 820, bottom: bottom)
        canvas.puff(band(90, 975, top: { _ in 370 }, bottom: bottom), 0.95, edge: 30, tone: .foam, low: 0.45)
        canvas.hole(SVGPath.path("M60 422L360 418C470 424 470 522 360 526L60 528Z"))
        canvas.rope(SVGPath.path("M100 398L370 396C520 400 520 480 640 500C760 515 870 470 960 430"), width: 28, 1,
                    tone: .black, low: 0.55)
        canvas.rope(PictureCanvas.line([(105, 545), (420, 545)]), width: 20, 1, tone: .black, low: 0.55)
        upper(canvas, style, foot: 370)
    }

    // MARK: Soles

    private static let outline = "M230 20C330 20 395 110 405 230C413 330 350 420 342 520C336 640 385 760 372 870C360 950 300 980 230 980C160 980 100 950 88 870C76 760 112 660 112 560C112 440 46 340 55 230C66 100 130 20 230 20Z"

    /// Flat running sole, toe right: rounded heel, narrow arch, wide forefoot.
    private static let footOutline = "M30 230C30 130 90 85 180 85C280 85 340 120 440 125C540 128 610 50 730 48C880 46 975 130 975 215C975 310 880 385 750 395C640 405 560 330 440 325C330 320 290 375 180 375C90 375 30 330 30 230Z"

    private static func body(_ canvas: PictureCanvas, _ path: CGPath, _ tone: Tone) {
        canvas.puff(path, 0.7, edge: 40, tone: tone, low: 0.3)
    }

    /// Rubber pad with cross grooves; flatter with wear.
    private static func pad(_ canvas: PictureCanvas, _ style: PictureStyle, _ x: Double, _ y: Double, _ w: Double,
                            _ h: Double) {
        let rows = max(1, Int(h / 40))
        let step = h / Double(rows)
        let groove = step * (0.3 - 0.2 * min(style.wear, 1))
        for i in 0..<rows {
            let top = y + step * Double(i), end = top + step - groove
            canvas.lug([(x, top), (x + w, top), (x + w - 8, end), (x + 8, end)], base: 0.6, wear: style.wear,
                       tone: .rubber)
        }
    }

    private static func cutoutSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        body(canvas, SVGPath.path(outline), style.tone)
        let window = PictureCanvas.ellipse(228, 525, 100, 250)
        carbon(canvas, window, 0.3)
        canvas.rope(window, width: 26, 0.95, tone: .white, low: 0.5)
        pad(canvas, style, 110, 75, 240, 150)
        pad(canvas, style, 130, 850, 200, 90)
    }

    private static func frameSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let path = SVGPath.path(outline)
        body(canvas, path, style.tone)
        let open = SVGPath.path("M230 110C300 110 325 190 320 280C312 380 270 440 272 540C274 660 305 760 300 840C290 900 260 900 230 900C190 900 165 890 160 830C155 750 188 660 186 550C184 440 130 350 135 250C140 160 165 110 230 110Z")
        canvas.hole(open)
        canvas.rope(open, width: 46, 1, tone: .black, low: 0.55)
        canvas.stroke(open, width: 10, 1, tone: .alu)
        pad(canvas, style, 65, 190, 55, 150)
        pad(canvas, style, 340, 190, 55, 150)
        pad(canvas, style, 110, 800, 45, 110)
        pad(canvas, style, 310, 800, 45, 110)
    }

    private static func splitSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let path = SVGPath.path(footOutline)
        body(canvas, path, .foam)
        canvas.clip(path) {
            // Two plate tongues beside a deep central slot.
            canvas.puff(SVGPath.path("M440 215C560 80 690 60 800 65C900 75 990 130 1000 190L560 215Z"), 0.9,
                        edge: 24, tone: style.tone, low: 0.45)
            canvas.puff(SVGPath.path("M440 245C560 360 690 385 800 385C900 370 990 310 1000 250L560 245Z"), 0.9,
                        edge: 24, tone: style.tone, low: 0.45)
            pad(canvas, style, 740, 80, 120, 60)
            pad(canvas, style, 740, 315, 120, 60)
            pad(canvas, style, 80, 130, 160, 200)
        }
        canvas.hole(SVGPath.path("M1000 150L540 210C510 220 510 240 540 250L1000 295Z"))
    }

    private static func rockerSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let path = SVGPath.path(footOutline)
        body(canvas, path, .foam)
        canvas.clip(path) {
            // Curved-up toe and heel: each strip lies lower and darker than the one before.
            let steps: [(Double, Double, Tone)] = [(0, 0.6, style.tone), (55, 0.46, style.tone),
                                                  (115, 0.32, .calm), (170, 0.18, .black)]
            for (offset, height, tone) in steps {
                let toe = 690 + offset, heel = 300 - offset
                canvas.fill("M\(toe) 0Q\(toe + 90) 230 \(toe) 460L1000 460L1000 0Z", height, tone: tone)
                canvas.fill("M\(heel) 0Q\(heel - 90) 230 \(heel) 460L0 460L0 0Z", height, tone: tone)
            }
            pad(canvas, style, 330, 165, 110, 120)
            pad(canvas, style, 520, 120, 150, 200)
        }
    }

    private static func bevelSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        // Foot outline whose heel end is cut off diagonally.
        let path = SVGPath.path("M250 85C310 95 360 122 440 125C540 128 610 50 730 48C880 46 975 130 975 215C975 310 880 385 750 395C640 405 560 330 440 325C330 320 290 375 180 375L40 375Z")
        body(canvas, path, .foam)
        canvas.clip(path) {
            canvas.polygon([(250, 85), (450, 85), (240, 375), (40, 375)], 0.45, tone: style.tone)
            canvas.rope(PictureCanvas.line([(465, 70), (245, 390)]), width: 30, 1, tone: .black, low: 0.5)
            pad(canvas, style, 450, 170, 100, 110)
            pad(canvas, style, 660, 100, 240, 240)
        }
    }

    private static func flareSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let path = SVGPath.path("M25 230C25 90 75 8 175 8C300 8 340 140 460 140C560 140 610 55 730 53C880 50 975 130 975 215C975 310 880 385 750 392C640 398 560 315 460 315C340 315 300 452 175 452C75 452 25 370 25 230Z")
        body(canvas, path, .foam)
        canvas.clip(path) {
            // Coloured rim around the flared heel only.
            canvas.clip(PictureCanvas.rounded(0, 0, 340, 460, 0)) {
                canvas.stroke(path, width: 140, 0.95, tone: style.tone)
            }
            pad(canvas, style, 120, 145, 140, 170)
            pad(canvas, style, 660, 110, 240, 230)
        }
    }

    private static func stageSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let path = SVGPath.path(footOutline)
        canvas.puff(path, 0.45, edge: 30, tone: .foam, low: 0.25)
        // Raised coloured rear level, ending in one sharp transverse step.
        canvas.clip(PictureCanvas.rounded(0, 0, 510, 460, 0)) {
            canvas.puff(path, 1, edge: 40, tone: style.tone, low: 0.5)
        }
        canvas.clip(path) {
            canvas.box(510, 0, 38, 460, 0.15, tone: .black)
            pad(canvas, style, 90, 140, 160, 180)
            pad(canvas, style, 660, 110, 240, 230)
        }
    }

    private static func airSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let path = SVGPath.path(footOutline)
        body(canvas, path, .foam)
        canvas.clip(path) {
            pad(canvas, style, 520, 150, 100, 150)
            pad(canvas, style, 660, 100, 240, 240)
        }
        // Large see-through oval in the heel.
        canvas.rope(PictureCanvas.ellipse(235, 230, 170, 100), width: 40, 1, tone: style.tone, low: 0.55)
        canvas.hole(PictureCanvas.ellipse(235, 230, 160, 90))
    }
}
