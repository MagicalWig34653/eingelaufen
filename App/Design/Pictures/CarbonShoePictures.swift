import CoreGraphics

/// Futuristic carbon racing shoes: side view (toe right) and view from below.
/// Soles lie flat with the toe right, except the upright one (cutout).
enum CarbonShoePictures {
    static let all: [Picture] = [cutoutPlate, carbonFrame, splitToe, rocker, bevelHeel, flareHeel, twoStage, airHeel]

    private static func shoe(_ id: String, _ colorways: [Tone],
                             side: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void,
                             sole: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void,
                             upright: Bool = false, sideHeight: Double = 600,
                             key: (@Sendable (PictureCanvas, PictureStyle) -> Void)? = nil) -> Picture {
        Picture(id: id, group: .carbonShoes, colorways: colorways,
                side: PictureDrawing(width: 1040, height: sideHeight, material: .foam, draw: side),
                sole: PictureDrawing(width: upright ? 460 : 1000, height: upright ? 1000 : key == nil ? 460 : 850,
                                     material: .foam) { canvas, style in
                    sole(canvas, style)
                    key?(canvas, style)
                })
    }

    private static let cutoutPlate = shoe("shoe.cutoutPlate", [.orange, .petrol, .white],
                                          side: { cutoutSide($0, $1) }, sole: { cutoutSole($0, $1) },
                                          key: { cutoutKey($0, $1) })
    private static let carbonFrame = shoe("shoe.carbonFrame", [.mustard, .red, .blue],
                                          side: { frameSide($0, $1) }, sole: { frameSole($0, $1) },
                                          key: { frameKey($0, $1) })
    private static let splitToe = shoe("shoe.splitToe", [.plum, .green, .blue],
                                       side: { splitSide($0, $1) }, sole: { splitSole($0, $1) },
                                       sideHeight: 960)
    private static let rocker = shoe("shoe.rocker", [.red, .white, .petrol],
                                     side: { rockerSide($0, $1) }, sole: { rockerSole($0, $1) },
                                        key: { rockerKey($0, $1) })
    private static let bevelHeel = shoe("shoe.bevelHeel", [.blue, .orange, .sand],
                                        side: { bevelSide($0, $1) }, sole: { bevelSole($0, $1) },
                                        key: { bevelKey($0, $1) })
    private static let flareHeel = shoe("shoe.flareHeel", [.green, .mustard, .blue],
                                        side: { flareSide($0, $1) }, sole: { flareSole($0, $1) },
                                        key: { flareKey($0, $1) })
    private static let twoStage = shoe("shoe.twoStage", [.plum, .orange, .alu],
                                       side: { stageSide($0, $1) }, sole: { stageSole($0, $1) },
                                        key: { stageKey($0, $1) })
    private static let airHeel = shoe("shoe.airHeel", [.petrol, .red, .mustard],
                                      side: { airSide($0, $1) }, sole: { airSole($0, $1) },
                                        key: { airKey($0, $1) })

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
        let top: (Double) -> Double = { _ in 340 }
        let bottom: (Double) -> Double = { x in
            x > 760 ? 580 - (x - 760) * (x - 760) * 0.0022 : x < 230 ? 580 - (230 - x) * 0.6 : 580
        }
        pads(canvas, style, 190, 820, bottom: bottom)
        canvas.puff(band(130, 975, top: top, bottom: bottom), 0.95, edge: 26, tone: .foam, low: 0.45)
        // One large hole through the midsole; only the thin plate spans its roof.
        let window = SVGPath.path("M255 415L770 415Q830 470 735 530L340 530Q260 500 255 415Z")
        canvas.hole(window)
        canvas.stroke(window, width: 22, 0.8, tone: .black)
        upper(canvas, style, foot: 340)
    }

    private static func frameSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        pads(canvas, style, 190, 850, bottom: { _ in 565 })
        upper(canvas, style, foot: 350)
        // One closed, very thick carbon frame all around the sole, longer than the upper on both ends.
        let frame = PictureCanvas.rounded(65, 370, 930, 175, 85)
        canvas.puff(frame, 0.6, edge: 24, tone: .foam, low: 0.45)
        canvas.rope(frame, width: 76, 1, tone: .black, low: 0.55)
        canvas.stroke(frame, width: 12, 1, tone: .alu)
        for x in [230.0, 530, 830] {
            for y in [370.0, 545] { canvas.disk(x, y, 17, 1, tone: style.tone) }
        }
    }

    private static func splitSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { _ in 560 }
        pads(canvas, style, 180, 920, bottom: bottom)
        canvas.puff(band(135, 990, top: { _ in 370 }, bottom: bottom), 0.95, edge: 30, tone: .foam, low: 0.45)
        upper(canvas, style, foot: 370)
        // The sole seen from below: its front end is split in two by a deep slot.
        canvas.at(40, 620, scaleY: 0.72) {
            let sole = SVGPath.path(footOutline)
            canvas.puff(sole, 0.7, edge: 40, tone: style.tone, low: 0.3)
            let slot = SVGPath.path("M1000 130L560 195Q510 218 560 245L1000 310Z")
            canvas.hole(slot)
            canvas.stroke(slot, width: 26, 0.9, tone: .black)
        }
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
        let bottom: (Double) -> Double = { x in x > 800 ? 520 - (x - 800) * (x - 800) * 0.0024 : 520 }
        pads(canvas, style, 390, 840, bottom: bottom)
        // A long pointed tail reaching back and down far behind the heel; thin foam under the forefoot.
        let fin = SVGPath.path("M5 585C90 470 200 350 340 365L560 400L995 400L995 430C950 495 870 522 780 522L420 522C280 530 150 560 5 585Z")
        canvas.puff(fin, 0.95, edge: 30, tone: .foam, low: 0.45)
        canvas.rope(SVGPath.path("M30 565C120 480 220 400 350 405L960 420"), width: 30, 1, tone: style.tone, low: 0.55)
        canvas.at(280, 0, scaleX: 0.73) { upper(canvas, style, foot: 390) }
    }

    private static func stageSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        pads(canvas, style, 210, 510, bottom: { _ in 575 })
        pads(canvas, style, 560, 860, bottom: { _ in 475 })
        // One solid tall midsole with a single stair step along its bottom edge.
        let midsole = SVGPath.path("M130 330L985 330L985 400Q965 470 870 475L525 475L525 575L210 575Q130 565 130 480Z")
        canvas.puff(midsole, 0.95, edge: 30, tone: .foam, low: 0.45)
        upper(canvas, style, foot: 330)
    }

    private static func airSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let bottom: (Double) -> Double = { x in x > 720 ? 590 - (x - 720) * (x - 720) * 0.0015 : 590 }
        pads(canvas, style, 110, 820, bottom: bottom)
        canvas.puff(band(90, 975, top: { _ in 340 }, bottom: bottom), 0.95, edge: 30, tone: .foam, low: 0.45)
        // A big round tunnel right through the heel.
        let tunnel = PictureCanvas.ellipse(285, 468, 175, 92)
        canvas.hole(tunnel)
        canvas.stroke(tunnel, width: 30, 1, tone: style.tone)
        upper(canvas, style, foot: 340)
    }

    // MARK: Profile symbols

    private static func rockerKey(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.profileKey("M20 520Q500 830 980 520L995 590Q500 1100 5 590Z", tone: style.tone)
    }

    private static func bevelKey(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.profileKey("M30 540L970 540L970 750Q940 810 870 815L390 815Z", tone: style.tone)
    }

    private static func flareKey(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.profileKey("M10 500C100 520 190 640 370 650L990 650L990 710Q940 815 820 815L120 815C40 760 0 620 10 500Z",
                          tone: style.tone)
    }

    private static func stageKey(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.profileKey("M30 510L970 510L970 640L520 640L520 825L30 825Z", tone: style.tone)
    }

    private static func airKey(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.profileKey("M30 530L970 530Q1000 560 970 640Q900 820 760 820L120 820Q20 800 30 530Z", tone: style.tone,
                          holes: [PictureCanvas.ellipse(300, 675, 190, 92)])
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
        let path = SVGPath.path(footOutline)
        body(canvas, path, style.tone)
        canvas.clip(path) {
            pad(canvas, style, 70, 130, 130, 200)
            pad(canvas, style, 800, 100, 140, 240)
        }
        // Long open midsole: a carbon plate shows in the slot.
        let window = PictureCanvas.ellipse(495, 228, 255, 68)
        carbon(canvas, window, 0.3)
        canvas.rope(window, width: 30, 0.95, tone: .white, low: 0.5)
    }

    private static func cutoutKey(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.profileKey("M30 530L970 530Q1000 560 970 660Q900 820 760 820L120 820Q20 800 30 530Z", tone: style.tone,
                          holes: [PictureCanvas.ellipse(495, 675, 340, 62)])
    }

    private static func frameSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let path = SVGPath.path(footOutline)
        body(canvas, path, style.tone)
        // Thick carbon frame around the edge, the inside clearly sunk.
        canvas.clip(path) {
            canvas.fill(path, 0.2, tone: style.tone)
            carbon(canvas, path, 0.2)
            let inner = SVGPath.path("M140 220C140 180 200 170 300 185C420 205 500 220 640 150C760 110 870 140 870 215C870 290 780 310 660 300C520 270 420 240 300 255C200 275 140 270 140 220Z")
            canvas.puff(inner, 0.4, edge: 18, tone: style.tone, low: 0.15)
            canvas.stroke(path, width: 96, 1, tone: .black)
            canvas.stroke(path, width: 24, 0.95, tone: .alu)
        }
        // Small rubber pads on the sunk floor at forefoot and heel.
        pad(canvas, style, 180, 205, 110, 55)
        pad(canvas, style, 690, 180, 120, 85)
    }

    private static func frameKey(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let profile = "M60 560L940 560Q975 590 940 680Q880 800 750 800L140 800Q50 780 60 560Z"
        canvas.profileKey(profile, tone: style.tone, holes: [])
        // The same thick black frame runs all round the profile.
        canvas.stroke(SVGPath.path(profile), width: 60, 1, tone: .black)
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
        let path = SVGPath.path(footOutline)
        body(canvas, path, style.tone)
        canvas.clip(path) {
            // Heel cut diagonally: a lighter, lower facet with a hard edge inside the outline.
            canvas.polygon([(0, 0), (360, 0), (190, 460), (0, 460)], 0.45, tone: .foam)
            canvas.stroke(PictureCanvas.line([(360, 0), (190, 460)]), width: 24, 1, tone: .black)
            pad(canvas, style, 450, 170, 100, 110)
            pad(canvas, style, 660, 100, 240, 240)
        }
    }

    private static func flareSole(_ canvas: PictureCanvas, _ style: PictureStyle) {
        // The heel spreads into a wide fish tail far behind the narrow midfoot.
        let path = SVGPath.path("M10 6C100 60 230 170 420 165C530 160 600 60 730 55C880 55 975 140 975 230C975 320 880 400 750 400C620 400 540 300 420 295C230 290 100 400 10 454Q120 230 10 6Z")
        body(canvas, path, .foam)
        canvas.clip(path) {
            canvas.clip(PictureCanvas.rounded(0, 0, 380, 460, 0)) {
                canvas.fill(path, 0.85, tone: style.tone)
                canvas.stroke(path, width: 40, 1, tone: .black)
            }
            pad(canvas, style, 660, 125, 240, 200)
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
