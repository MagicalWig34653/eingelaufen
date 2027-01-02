import CoreGraphics

/// Running shoes: side view with the toe to the right, outsole seen from below with the toe to the right.
enum RunningShoePictures {
    static let all: [Picture] = [
        shoe("shoe.daily", [.blue, .red, .olive], daily, dailyTread),
        shoe("shoe.maxCushion", [.petrol, .plum, .mustard], maxCushion, maxCushionTread),
        shoe("shoe.racePlate", [.orange, .green, .blue], racePlateTread) { racePlateSide($0, $1) },
        shoe("shoe.tempo", [.mustard, .red, .petrol], tempo, tempoTread, speedLines: true),
        shoe("shoe.stability", [.calm, .blue, .sand], stability, stabilityTread),
        shoe("shoe.barefoot", [.leather, .olive, .plum], barefootTread) { barefootSide($0, $1) },
        shoe("shoe.trackSpike", [.red, .petrol, .gold], trackSpike, trackSpikeTread),
        shoe("shoe.crossSpike", [.green, .orange, .blue], crossSpike, crossSpikeTread),
        shoe("shoe.trailLight", [.sand, .petrol, .red], trailLight, trailLightTread),
        shoe("shoe.trailRugged", [.olive, .orange, .plum], trailRugged, trailRuggedTread),
        shoe("shoe.trailHigh", [.petrol, .orange, .plum], trailHigh, trailHighTread),
        shoe("shoe.winter", [.paint, .red, .olive], winter, winterTread),
    ]

    // MARK: Models

    private enum Extra: Sendable {
        case none, post, spikeGuard, mudguard, bumper, gaiter, ankle
    }

    /// Side view in a 1000 x 700 box.
    private struct Side: Sendable {
        var upper: String
        var midsole: String
        /// Lower edge of the midsole, heel to toe; lugs and spikes hang from it.
        var ground: [(Double, Double)]
        var lugs: Int
        var lugDepth: Double
        var spikes: [Double] = []
        var spikeLength: Double = 0
        var collar: String
        /// First and last lace.
        var laces: (Double, Double, Double, Double)
        var laceCount: Int
        var extra: Extra = .none
    }

    /// Outline of an outsole in a 1000 x 560 box (centre line y = 280); half widths per side.
    private struct Outline: Sendable {
        var heel: Double
        var waistTop: Double
        var waistBottom: Double
        var fore: Double
        /// 0 = pointed toe, 1 = square toe.
        var toe: Double
        var start: Double = 50
        var end: Double = 950
    }

    /// What peeks out behind the heel when the shoe is seen from below.
    private enum Behind: Sendable {
        case none, collar, gaiter
    }

    private struct Tread: Sendable {
        var outline: Outline
        /// Replaces the generic outline.
        var shape: String? = nil
        /// Coloured edge around the sole.
        var ring = true
        var behind: Behind = .none
        /// Side-profile symbol under the sole, as SVG path in the space y 580...880.
        var profile: String? = nil
        /// Thick dark line inside the profile, as SVG path.
        var profileMark: String? = nil
        var draw: @Sendable (PictureCanvas, PictureStyle) -> Void
    }

    private static func shoe(_ id: String, _ colorways: [Tone], _ side: Side, _ tread: Tread,
                             speedLines: Bool = false) -> Picture {
        shoe(id, colorways, tread) { canvas, style in
            guard speedLines else { return drawSide(canvas, style, side) }
            canvas.at(220, 110, scaleX: 0.78, scaleY: 0.78) { drawSide(canvas, style, side) }
            for (x, y) in [(20.0, 370.0), (80, 450), (20, 530)] {
                canvas.rope(PictureCanvas.line([(x, y), (x + 190, y)]), width: 36, 1, tone: style.tone, low: 0.5)
            }
        }
    }

    private static func shoe(_ id: String, _ colorways: [Tone], _ tread: Tread,
                             side: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void) -> Picture {
        Picture(id: id, group: .runningShoes, colorways: colorways,
                side: PictureDrawing(width: 1000, height: 700, relief: 0.85, material: .foam, draw: side),
                sole: PictureDrawing(width: 1000, height: tread.profile == nil ? 560 : 900, relief: 0.8,
                                     material: .foam) { canvas, style in
                    drawSole(canvas, style, tread)
                    if let profile = tread.profile { canvas.profileKey(profile, tone: style.tone) }
                    if let mark = tread.profileMark {
                        canvas.rope(SVGPath.path(mark), width: 66, 1, tone: .black, low: 0.7)
                    }
                })
    }

    // MARK: Side views

    private static let daily = Side(
        upper: "M95 450C75 380 90 300 115 250C108 215 135 195 165 208C200 260 290 265 370 225L405 185C425 165 455 170 470 195L520 250C620 330 720 350 830 375C915 395 955 440 940 490L100 500Z",
        midsole: "M75 440C250 470 500 455 700 450C820 445 900 430 955 425C985 455 940 505 860 535C780 562 690 565 600 565L170 565C110 565 75 540 65 500C60 470 62 450 75 440Z",
        ground: [(120, 556), (250, 564), (600, 564), (760, 556), (880, 522), (945, 478)],
        lugs: 11, lugDepth: 22,
        collar: "M135 228C200 290 320 285 400 205",
        laces: (485, 235, 715, 355), laceCount: 5)

    private static let maxCushion = Side(
        upper: "M135 360C115 290 125 215 150 165C145 130 175 115 205 130C240 185 320 185 385 145L415 100C435 80 470 85 485 110L535 170C630 250 720 270 800 290C880 315 910 345 900 390L140 400Z",
        midsole: "M45 340C200 320 320 385 500 380C680 375 770 310 900 325C975 345 985 385 955 425C880 540 770 610 620 610L260 610C150 610 70 540 45 450C30 400 30 360 45 340Z",
        ground: [(100, 545), (170, 595), (280, 610), (620, 608), (760, 580), (880, 510), (950, 430)],
        lugs: 8, lugDepth: 16,
        collar: "M175 150C230 210 330 205 410 120",
        laces: (500, 150, 720, 275), laceCount: 5)

    private static let tempo = Side(
        upper: "M100 505C85 455 95 400 120 370C125 345 150 340 170 355C215 390 310 395 380 360L415 330C435 315 455 320 470 340C570 420 720 430 850 455C930 470 975 500 975 525L110 530Z",
        midsole: "M80 495C300 515 600 505 850 500C920 495 965 500 985 510C970 545 900 565 790 575L150 575C100 570 80 540 80 495Z",
        ground: [(130, 572), (600, 575), (800, 572), (900, 558), (970, 528)],
        lugs: 13, lugDepth: 12,
        collar: "M135 375C210 420 340 410 410 345",
        laces: (480, 368, 700, 445), laceCount: 5)

    private static let stability = Side(
        upper: "M80 440C55 350 70 250 100 190C100 150 135 135 170 155C200 215 300 230 375 190L405 140C425 115 465 120 480 150L535 230C640 320 750 340 860 365C945 390 975 440 960 490L90 500Z",
        midsole: "M20 420C300 450 600 440 975 440C995 480 995 530 975 575L30 575C15 530 10 470 20 420Z",
        ground: [(40, 572), (970, 572)],
        lugs: 12, lugDepth: 24,
        collar: "M135 175C200 260 320 250 400 165",
        laces: (500, 195, 750, 350), laceCount: 6,
        extra: .post)

    private static let trackSpike = Side(
        upper: "M115 480C90 420 100 340 135 300C140 275 165 270 185 285C220 340 310 350 385 320L420 290C440 275 465 280 478 300C570 390 700 430 830 460C920 480 975 505 985 535C800 560 500 520 300 520C220 525 150 520 115 480Z",
        midsole: "M120 470C200 500 300 480 480 490C650 500 800 505 985 525C985 540 950 550 900 555C780 570 620 560 500 540C380 520 200 540 140 510Z",
        ground: [(540, 547), (700, 562), (850, 562), (950, 545)],
        lugs: 0, lugDepth: 0,
        spikes: [590, 670, 750, 830, 905], spikeLength: 55,
        collar: "M150 305C220 365 340 365 415 305",
        laces: (490, 325, 720, 432), laceCount: 6,
        extra: .spikeGuard)

    private static let crossSpike = Side(
        upper: "M105 455C80 380 85 290 115 235C115 200 145 190 172 208C210 260 300 270 375 232L405 195C425 175 455 180 470 205L525 270C630 345 740 365 850 385C940 405 975 450 960 500L115 510Z",
        midsole: "M95 430C200 460 350 490 550 495C720 495 860 480 965 465C975 505 930 535 850 545L200 545C140 535 100 500 95 430Z",
        ground: [(200, 545), (500, 545), (850, 545), (930, 525)],
        lugs: 4, lugDepth: 18,
        spikes: [520, 610, 700, 790, 870], spikeLength: 100,
        collar: "M140 232C210 295 320 290 395 215",
        laces: (485, 245, 700, 355), laceCount: 5,
        extra: .mudguard)

    private static let trailLight = Side(
        upper: "M100 440C80 370 85 300 120 260C90 235 75 190 110 180C145 170 160 215 180 240C220 280 300 285 380 250L415 215C435 200 460 205 475 225C560 320 700 360 840 385C920 400 955 440 945 485L105 490Z",
        midsole: "M80 390C250 440 500 420 700 420C830 415 920 390 965 370C1000 410 985 465 940 490C860 530 760 535 640 535L220 535C140 535 80 500 80 390Z",
        ground: [(140, 520), (260, 535), (650, 535), (800, 525), (920, 495)],
        lugs: 9, lugDepth: 48,
        collar: "M140 250C210 305 330 300 405 228",
        laces: (485, 260, 700, 355), laceCount: 4,
        extra: .bumper)

    private static let trailRugged = Side(
        upper: "M90 410C65 320 80 230 110 180C110 140 145 130 178 150C215 210 300 215 375 180L405 140C425 120 460 122 475 148L530 215C640 290 760 290 870 320C970 350 995 410 975 455L100 470Z",
        midsole: "M70 390C250 430 450 420 620 415C780 405 900 390 975 390C1000 430 960 475 880 490C800 505 700 505 620 505L170 505C100 500 65 455 70 390Z",
        ground: [(110, 495), (220, 505), (700, 505), (860, 494), (960, 450)],
        lugs: 7, lugDepth: 78,
        collar: "M145 170C210 245 320 240 400 160",
        laces: (495, 200, 750, 300), laceCount: 6,
        extra: .bumper)

    private static let trailHigh = Side(
        upper: "M105 440C80 360 90 300 125 265L420 245L475 225C500 245 520 270 540 290C640 345 760 350 870 375C940 395 975 430 960 475L110 490Z",
        midsole: "M65 420C200 470 400 465 600 450C780 435 880 420 970 370C1005 420 970 490 890 525C800 565 680 575 560 575L220 575C120 570 60 510 65 420Z",
        ground: [(140, 555), (260, 575), (600, 575), (780, 558), (900, 515), (960, 460)],
        lugs: 8, lugDepth: 58,
        collar: "M135 100C220 140 330 122 425 72",
        laces: (450, 170, 720, 345), laceCount: 7,
        extra: .ankle)

    private static let winter = Side(
        upper: "M95 455C75 370 95 300 160 255L190 240L215 50C270 30 350 30 405 45L440 230C500 280 620 300 760 320C900 340 975 400 970 485L100 500Z",
        midsole: "M70 435C250 460 500 450 700 450C850 450 930 440 980 440C1000 490 960 540 880 555C800 570 700 570 620 570L160 570C90 560 60 505 70 435Z",
        ground: [(100, 555), (200, 570), (700, 570), (880, 556), (960, 510)],
        lugs: 14, lugDepth: 30,
        collar: "M215 55C270 75 350 75 405 50",
        laces: (460, 275, 720, 340), laceCount: 0,
        extra: .gaiter)

    /// Race shoe pulled apart: upper on its foam, a thick curved plate and the outsole foam, with clear air between.
    private static func racePlateSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.at(0, -110) {
            let upper = SVGPath.path("M120 330C105 270 125 215 165 185C175 160 200 160 215 178C255 230 340 245 415 215L450 190C472 172 500 180 515 205L570 260C670 320 780 335 880 350C945 362 980 385 975 420L130 430Z")
            canvas.puff(upper, 0.74, edge: 60, tone: style.tone)
            canvas.rope(SVGPath.path("M165 200C220 265 350 270 440 200"), width: 32, 0.98, tone: .fabric)
            for i in 0..<5 {
                let x: Double = 520 + Double(i) * 52
                let y: Double = 225 + Double(i) * 26
                canvas.rope(PictureCanvas.line([(x - 14, y + 34), (x + 18, y - 6)]), width: 20, 1, tone: .foam)
            }
        }
        canvas.puff(SVGPath.path("M100 300C300 325 700 325 985 300C990 350 950 375 900 378L200 380C130 372 105 345 100 300Z"),
                    1, edge: 26, low: 0.45)
        let plate = SVGPath.path("M50 425C220 525 450 520 640 485C800 455 900 420 965 365")
        canvas.rope(plate, width: 70, 1, tone: .black, low: 0.6)
        canvas.stroke(plate, width: 12, 1, tone: .alu)
        let depth: Double = 26 * (1 - 0.6 * min(style.wear, 1))
        for i in 0..<9 {
            let x: Double = 180 + Double(i) * 80
            canvas.lug([(x, 650), (x + 62, 650), (x + 52, 660 + depth), (x + 10, 660 + depth)], base: 0.55,
                       wear: style.wear, tone: .rubber)
        }
        canvas.puff(SVGPath.path("M90 585L900 580C940 570 970 550 985 525C990 610 940 660 870 665L190 668C130 660 95 630 90 585Z"),
                    1, edge: 30, low: 0.45)
    }

    /// Barefoot shoe: a soft glove for the foot with four separate toes on a paper-thin flat sole.
    private static func barefootSide(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let worn = style.wear > 0.86
        let toes: [(Double, Double, Double, Double)] = [
            (560, 420, 790, 225), (590, 450, 900, 330), (600, 480, 955, 445), (580, 520, 960, 555),
        ]
        for (x0, y0, x1, y1) in toes {
            canvas.rope(PictureCanvas.line([(x0, y0), (x1, y1)]), width: 72, 0.9, tone: style.tone, low: 0.5)
        }
        let upper = SVGPath.path("M95 470C70 380 80 280 130 240C150 220 185 225 205 255C260 310 340 315 400 260C430 240 465 245 490 270L640 390C670 440 660 520 620 575L130 575C105 550 100 510 95 470Z")
        canvas.puff(upper, 0.74, edge: 60, tone: style.tone)
        canvas.rope(SVGPath.path("M145 270C215 345 360 345 445 262"), width: 36, 0.98, tone: .fabric)
        canvas.rope(SVGPath.path("M110 590L960 592"), width: worn ? 14 : 22, 0.9, tone: .rubber, marker: worn)
    }

    // MARK: Side drawing

    private static func drawSide(_ canvas: PictureCanvas, _ style: PictureStyle, _ shoe: Side) {
        let wear = min(style.wear, 1)
        let worn = style.wear > 0.86
        drawLugs(canvas, shoe, wear: wear, worn: worn)

        let upper = SVGPath.path(shoe.upper)
        canvas.puff(upper, 0.74, edge: 70, tone: style.tone)
        canvas.clip(upper) {
            // Knit texture.
            for row in 0..<28 {
                for column in 0..<52 {
                    let x: Double = Double(column) * 20 + Double(row % 2) * 10
                    let y: Double = Double(row) * 18 + 30
                    if x > 280 { canvas.disk(x, y, 4.5, 0.64, tone: style.tone) }
                }
            }
            // Heel counter and toe overlay.
            canvas.puff(PictureCanvas.ellipse(95, 420, 135, 150), 0.88, edge: 34, tone: style.tone, low: 0.6)
            canvas.puff(PictureCanvas.ellipse(960, 480, 140, 95), 0.86, edge: 34, tone: style.tone, low: 0.6)
        }
        drawUpperExtra(canvas, style, shoe)
        canvas.rope(SVGPath.path(shoe.collar), width: 32, 0.98, tone: .fabric)
        drawLaces(canvas, shoe)

        let midsole = SVGPath.path(shoe.midsole)
        canvas.puff(midsole, 1, edge: 40, low: 0.45)
        canvas.clip(midsole) {
            // The medial wedge stands alone, without a second line.
            if shoe.extra != .post {
                var groove: [(Double, Double)] = []
                for point in shoe.ground { groove.append((point.0, point.1 - 42)) }
                canvas.stroke(PictureCanvas.line(groove), width: 9, 0.66)
            }
            // Worn foam gets creases.
            let creases = Int((style.wear * 11).rounded())
            for i in 0..<creases {
                let x: Double = 130 + Double((i * 7) % 11) * 72
                let base = groundY(shoe.ground, x) - 45 + Double(i % 3) * 9
                canvas.stroke(SVGPath.path("M\(x) \(base)q28 \(14 + i % 2 * 8) 62 \(4 - i % 3 * 4)"), width: 8, 0.45,
                              tone: Tone(190, 184, 174), marker: worn)
            }
        }
        drawSoleExtra(canvas, shoe, midsole)
    }

    private static func groundY(_ ground: [(Double, Double)], _ x: Double) -> Double {
        guard let first = ground.first, let last = ground.last else { return 0 }
        if x <= first.0 { return first.1 }
        for i in 1..<ground.count where x <= ground[i].0 {
            let a = ground[i - 1], b = ground[i]
            return a.1 + (b.1 - a.1) * (x - a.0) / (b.0 - a.0)
        }
        return last.1
    }

    private static func drawLugs(_ canvas: PictureCanvas, _ shoe: Side, wear: Double, worn: Bool) {
        guard let first = shoe.ground.first?.0, let last = shoe.ground.last?.0 else { return }
        if shoe.lugs > 0 {
            let step: Double = (last - first) / Double(shoe.lugs)
            let depth: Double = shoe.lugDepth * (1 - 0.45 * wear)
            // Deep lugs are wedges with gaps, shallow ones flat rubber pads.
            let deep = shoe.lugDepth > 25
            let top: Double = deep ? 0.34 : 0.45
            let tip: Double = deep ? 0.18 : 0.42
            for i in 0..<shoe.lugs {
                let x: Double = first + step * (Double(i) + 0.5)
                let y = groundY(shoe.ground, x)
                let slope = (groundY(shoe.ground, x + 10) - groundY(shoe.ground, x - 10)) / 20
                canvas.at(x, y, angle: atan(slope)) {
                    canvas.lug([(-step * top, -16), (step * top, -16), (step * tip, depth), (-step * tip, depth)],
                               base: 0.5, wear: wear, tone: .rubber)
                }
            }
        }
        for x in shoe.spikes {
            let y = groundY(shoe.ground, x) - 8
            let length: Double = shoe.spikeLength * (1 - 0.4 * wear)
            canvas.polygon([(x - 18, y), (x + 18, y), (x + 8, y + length)], 0.9, tone: .steel, marker: worn)
        }
    }

    private static func drawLaces(_ canvas: PictureCanvas, _ shoe: Side) {
        guard shoe.laceCount > 0 else { return }
        let (x0, y0, x1, y1) = shoe.laces
        for i in 0..<shoe.laceCount {
            let t: Double = Double(i) / Double(max(1, shoe.laceCount - 1))
            let x: Double = x0 + (x1 - x0) * t
            let y: Double = y0 + (y1 - y0) * t
            canvas.disk(x - 14, y + 34, 11, 0.5, tone: .steel)
            canvas.rope(PictureCanvas.line([(x - 14, y + 34), (x + 18, y - 6)]), width: 20, 1, tone: .foam)
        }
    }

    private static func drawUpperExtra(_ canvas: PictureCanvas, _ style: PictureStyle, _ shoe: Side) {
        switch shoe.extra {
        case .mudguard:
            canvas.clip(SVGPath.path(shoe.upper)) {
                canvas.puff(SVGPath.path("M40 390C300 450 650 450 760 390C820 340 900 360 1000 410L1000 600L40 600Z"), 0.9,
                            edge: 30, tone: .rubber, low: 0.55)
            }
        case .spikeGuard:
            canvas.rope(SVGPath.path("M160 470C400 440 650 450 940 520"), width: 26, 0.95, tone: .white)
        case .gaiter:
            canvas.puff(SVGPath.path("M192 245L215 50C270 30 350 30 405 45L440 232C360 260 270 262 192 245Z"), 0.82,
                        edge: 36, tone: .fabric, low: 0.4)
            for i in 0..<5 {
                let y: Double = 80 + Double(i) * 34
                canvas.stroke(SVGPath.path("M\(212 - i * 4) \(y)q95 24 \(198 + i * 9) -4"), width: 9, 0.45, tone: .calm)
            }
            // Storm flap with zip over the laces.
            canvas.puff(SVGPath.path("M420 225C520 285 660 300 790 325L770 390C640 385 500 350 400 290Z"), 0.93,
                        edge: 24, tone: style.tone, low: 0.55)
            canvas.stroke(SVGPath.path("M430 260C530 325 640 340 750 355"), width: 14, 0.5, tone: .steel, dash: [8, 10],
                          cap: .butt)
        case .ankle:
            // Padded knit ankle collar.
            canvas.puff(SVGPath.path("M130 300C150 230 145 170 130 95C220 135 330 120 430 65C430 150 445 200 500 255C420 325 220 345 130 300Z"),
                        0.84, edge: 40, tone: .alu, low: 0.45)
            for i in 0..<6 {
                let x: Double = 175 + Double(i) * 45
                let y: Double = 150 - Double(i) * 7
                canvas.stroke(SVGPath.path("M\(x) \(y)q14 70 6 \(140 - i * 4)"), width: 14, 0.55, tone: .steel)
            }
            canvas.rope(SVGPath.path(shoe.collar), width: 72, 1, tone: .fabric)
            canvas.rope(SVGPath.path("M860 525C940 500 975 460 960 400"), width: 60, 1, tone: .rubber)
        default:
            break
        }
    }

    private static func drawSoleExtra(_ canvas: PictureCanvas, _ shoe: Side, _ midsole: CGPath) {
        switch shoe.extra {
        case .post:
            // Dark red support wedge under the arch only; the heel stays plain.
            canvas.clip(midsole) {
                let wedge = SVGPath.path("M300 610L380 455C450 420 580 420 640 455L720 610Z")
                canvas.puff(wedge, 0.95, edge: 22, tone: Tone(140, 38, 34), low: 0.5)
                canvas.stroke(wedge, width: 20, 0.35, tone: .black)
            }
        case .bumper:
            canvas.rope(SVGPath.path("M870 470C930 465 970 435 962 400"), width: 46, 1, tone: .rubber)
        default:
            break
        }
    }

    // MARK: Outsoles

    private static func outline(_ o: Outline) -> CGPath {
        let c: Double = 280
        let path = CGMutablePath()
        let heelX: Double = o.start + 140
        let waistX: Double = 400
        let foreX: Double = 700
        let shoulder: Double = o.end - 200 + 150 * o.toe
        let nose: Double = o.fore * (0.25 + 0.65 * o.toe)
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        path.move(to: p(o.start, c))
        path.addCurve(to: p(heelX, c - o.heel), control1: p(o.start, c - o.heel * 0.75), control2: p(o.start + 45, c - o.heel))
        path.addCurve(to: p(waistX, c - o.waistTop), control1: p(heelX + 90, c - o.heel), control2: p(waistX - 90, c - o.waistTop))
        path.addCurve(to: p(foreX, c - o.fore), control1: p(waistX + 110, c - o.waistTop), control2: p(foreX - 110, c - o.fore))
        path.addCurve(to: p(o.end, c), control1: p(shoulder, c - o.fore), control2: p(o.end, c - nose))
        path.addCurve(to: p(foreX, c + o.fore), control1: p(o.end, c + nose), control2: p(shoulder, c + o.fore))
        path.addCurve(to: p(waistX, c + o.waistBottom), control1: p(foreX - 110, c + o.fore),
                      control2: p(waistX + 110, c + o.waistBottom))
        path.addCurve(to: p(heelX, c + o.heel), control1: p(waistX - 90, c + o.waistBottom), control2: p(heelX + 90, c + o.heel))
        path.addCurve(to: p(o.start, c), control1: p(o.start + 45, c + o.heel), control2: p(o.start, c + o.heel * 0.75))
        path.closeSubpath()
        return path
    }

    private static func drawSole(_ canvas: PictureCanvas, _ style: PictureStyle, _ tread: Tread) {
        let path = tread.shape.map { SVGPath.path($0) } ?? outline(tread.outline)
        drawBehindHeel(canvas, style, tread.behind)
        canvas.puff(path, 0.62, edge: 60, low: 0.3)
        if tread.ring { drawRim(canvas, style, path, width: 56) }
        tread.draw(canvas, style)
        // Worn foam gets creases.
        let creases = Int((style.wear * 9).rounded())
        canvas.clip(path) {
            for i in 0..<creases {
                let x: Double = 330 + Double((i * 5) % 9) * 24
                let y: Double = 170 + Double((i * 4) % 9) * 26
                canvas.stroke(SVGPath.path("M\(x) \(y)q\(18 + i % 2 * 10) 26 4 58"), width: 8, 0.4,
                              tone: Tone(150, 144, 136), marker: style.wear > 0.86)
            }
        }
    }

    private static func drawRim(_ canvas: PictureCanvas, _ style: PictureStyle, _ path: CGPath, width: Double) {
        canvas.clip(path) {
            canvas.stroke(path, width: width, 0.68, tone: style.tone)
        }
    }

    private static func drawBehindHeel(_ canvas: PictureCanvas, _ style: PictureStyle, _ behind: Behind) {
        switch behind {
        case .collar:
            canvas.puff(PictureCanvas.ellipse(215, 280, 185, 215), 0.8, edge: 60, tone: style.tone, low: 0.3)
            canvas.puff(PictureCanvas.ellipse(215, 280, 135, 165), 0.55, edge: 30, tone: .fabric, low: 0.3)
        case .gaiter:
            for i in 0..<5 {
                let x: Double = 35 + Double(i) * 42
                canvas.puff(PictureCanvas.rounded(x, 90, 40, 380, 20), 0.7, edge: 18, tone: .fabric, low: 0.3)
            }
        case .none:
            break
        }
    }

    /// Curved rubber patch; flattens with wear.
    private static func patch(_ canvas: PictureCanvas, _ style: PictureStyle, _ svg: String) {
        let height: Double = 0.65 + 0.35 * (1 - min(style.wear, 1))
        canvas.puff(SVGPath.path(svg), height, edge: 20, tone: .rubber, low: 0.5, marker: style.wear > 0.86)
    }

    /// Rubber tread element; flattens with wear.
    private static func pad(_ canvas: PictureCanvas, _ style: PictureStyle, _ points: [(Double, Double)]) {
        canvas.lug(points, base: 0.6, wear: style.wear, tone: .rubber)
    }

    private static func block(_ canvas: PictureCanvas, _ style: PictureStyle, _ x: Double, _ y: Double, _ w: Double,
                              _ h: Double) {
        pad(canvas, style, [(x + 8, y), (x + w - 8, y), (x + w, y + 8), (x + w, y + h - 8), (x + w - 8, y + h),
                            (x + 8, y + h), (x, y + h - 8), (x, y + 8)])
    }

    private static func dot(_ canvas: PictureCanvas, _ style: PictureStyle, _ x: Double, _ y: Double, _ r: Double,
                            sides: Int = 10, turn: Double = 0) {
        var points: [(Double, Double)] = []
        for i in 0..<sides {
            let a: Double = Double(i) / Double(sides) * 2 * .pi + turn
            points.append((x + cos(a) * r, y + sin(a) * r))
        }
        pad(canvas, style, points)
    }

    private static func spike(_ canvas: PictureCanvas, _ style: PictureStyle, _ x: Double, _ y: Double, _ r: Double) {
        let worn = style.wear > 0.86
        canvas.disk(x, y, r, 0.75, tone: .alu)
        canvas.disk(x, y, r * 0.55, 0.9, tone: .steel, marker: worn)
        canvas.disk(x, y, r * 0.25 * (1 - 0.5 * min(style.wear, 1)), 1, tone: .white, marker: worn)
    }

    /// Daily trainer: horseshoe heel, forefoot with cross flex grooves.
    private static let dailyTread = Tread(
        outline: Outline(heel: 150, waistTop: 115, waistBottom: 95, fore: 180, toe: 0.45)
    ) { canvas, style in
        pad(canvas, style, [(75, 250), (100, 180), (180, 140), (310, 150), (300, 215), (190, 215), (160, 280),
                            (190, 345), (300, 345), (310, 410), (180, 420), (100, 380), (75, 310)])
        let path = outline(Outline(heel: 150, waistTop: 115, waistBottom: 95, fore: 180, toe: 0.45))
        canvas.clip(path) {
            canvas.puff(PictureCanvas.rounded(540, 60, 370, 440, 0), 0.8, edge: 20, tone: .steel, low: 0.5)
            let width: Double = 30 - 18 * min(style.wear, 1)
            for i in 0..<4 {
                let x: Double = 580 + Double(i) * 90
                canvas.stroke(SVGPath.path("M\(x) 40q60 240 0 480"), width: width, 0.2, tone: .black)
            }
        }
    }

    private static let maxCushionOutline = Outline(heel: 225, waistTop: 195, waistBottom: 175, fore: 260, toe: 0.7)

    /// Maximum cushioning: wide heel and forefoot, narrower waist, thick foam rim around a few large pads.
    private static let maxCushionTread = Tread(
        outline: maxCushionOutline, ring: false
    ) { canvas, style in
        // Very wide full sole covered in soft foam segments, no rim.
        let height: Double = 1 - 0.3 * min(style.wear, 1)
        canvas.clip(outline(maxCushionOutline)) {
            for (x, w) in [(60.0, 180.0), (255, 150), (420, 170), (605, 170), (790, 170)] {
                for y in [40.0, 285] {
                    canvas.puff(PictureCanvas.rounded(x, y, w, 235, 60), height, edge: 55, tone: style.tone, low: 0.4,
                                marker: style.wear > 0.86)
                }
            }
        }
    }

    /// Race shoe: full outline with a forked carbon plate visible through a large midfoot window.
    private static let racePlateTread = Tread(
        outline: Outline(heel: 140, waistTop: 95, waistBottom: 80, fore: 180, toe: 0.35),
        profile: "M30 590L970 590Q1000 700 900 800L200 830Q40 830 30 700Z",
        profileMark: "M90 655C250 790 500 785 680 720C800 680 880 650 935 625"
    ) { canvas, style in
        // One full-length spoon-shaped carbon plate, dark and woven, in a light sole.
        let plate = SVGPath.path("M140 280C140 225 200 215 280 235C380 260 470 255 560 190C660 115 880 140 890 280C880 420 660 445 560 370C470 305 380 300 280 325C200 345 140 335 140 280Z")
        canvas.fill(plate, 0.85, tone: .black)
        canvas.clip(plate) {
            for i in -8..<22 {
                let x: Double = Double(i) * 60
                canvas.stroke(PictureCanvas.line([(x, 80), (x + 400, 480)]), width: 16, 0.95, tone: .calm)
            }
        }
        canvas.stroke(plate, width: 24, 1, tone: style.tone)
    }

    private static let tempoShape = "M50 280C50 195 100 170 180 170C280 170 330 235 450 235C560 235 610 140 730 140C860 140 985 205 985 270C985 340 870 420 740 415C620 410 560 325 450 325C330 325 280 390 180 390C100 390 50 365 50 280Z"

    /// Tempo trainer: slim filled outline, shallow flex grooves and a heel pad, no edge ring.
    private static let tempoTread = Tread(
        outline: Outline(heel: 110, waistTop: 45, waistBottom: 45, fore: 140, toe: 0.4, start: 50, end: 985),
        shape: tempoShape, ring: false
    ) { canvas, style in
        let path = SVGPath.path(tempoShape)
        canvas.puff(path, 0.75, edge: 60, tone: style.tone, low: 0.35)
        // Almost bare foam: a few small slanted rubber pods under the forefoot and two at the heel.
        for (x, y) in [(640.0, 185.0), (745, 175), (850, 200), (670, 330), (775, 340), (110, 235), (110, 300)] {
            canvas.lug([(x + 20, y), (x + 75, y), (x + 55, y + 42), (x, y + 42)], base: 0.6, wear: style.wear, tone: .rubber)
        }
        canvas.stroke(PictureCanvas.line([(230, 280), (900, 268)]), width: 16, 0.4, tone: .black)
    }

    /// Stability: a huge trussed support block bulges out of the inner midfoot.
    private static let stabilityTread = Tread(
        outline: Outline(heel: 150, waistTop: 120, waistBottom: 100, fore: 180, toe: 0.45)
    ) { canvas, style in
        block(canvas, style, 95, 190, 150, 180)
        let bars: [(Double, Double)] = [(730, 140), (815, 125), (890, 75)]
        for (x, half) in bars {
            canvas.lug([(x, 280 - half), (x + 50, 288 - half), (x + 50, 272 + half), (x, 280 + half)], base: 0.6,
                       wear: style.wear, tone: .steel)
        }
        canvas.puff(SVGPath.path("M240 270L720 270L650 550L310 550Z"), 0.95, edge: 22, tone: Tone(140, 38, 34), low: 0.5)
        canvas.rope(SVGPath.path("M300 515L375 310L475 515L575 310L655 515"), width: 34, 1, tone: .white, low: 0.7)
    }

    private static let barefootShape = "M60 280C60 190 110 150 200 150C300 150 380 180 470 165C570 145 630 55 735 50C815 50 865 90 885 150C915 180 935 215 935 250C975 300 985 370 955 430C920 500 830 510 745 500C650 490 590 400 480 370C400 350 300 410 200 410C110 410 60 370 60 280Z"

    /// Barefoot: foot shape with a very wide toe box, toe pads and a fine dot texture inside the rim.
    private static let barefootTread = Tread(
        outline: Outline(heel: 130, waistTop: 110, waistBottom: 80, fore: 230, toe: 1),
        shape: barefootShape, ring: false
    ) { canvas, style in
        let path = SVGPath.path(barefootShape)
        canvas.clip(path) {
            for column in 0..<14 {
                for row in -5...5 {
                    let x: Double = 130 + Double(column) * 48
                    let y: Double = 280 + Double(row) * 55 + Double(column % 2) * 27
                    if x < 760 { dot(canvas, style, x, y, 15, sides: 6) }
                }
            }
            canvas.stroke(SVGPath.path("M775 80Q730 280 790 475"), width: 20, 0.25, tone: .fabric)
        }
        let toes: [(Double, Double, Double)] = [(825, 122, 36), (862, 192, 39), (878, 270, 42), (862, 398, 72)]
        for (x, y, r) in toes { dot(canvas, style, x, y, r, sides: 16) }
        drawRim(canvas, style, path, width: 68)
    }

    /// Track spike: dark plate under the forefoot with six spikes, bare narrow heel.
    private static let trackSpikeTread = Tread(
        outline: Outline(heel: 72, waistTop: 58, waistBottom: 50, fore: 150, toe: 0, start: 40, end: 965)
    ) { canvas, style in
        canvas.puff(SVGPath.path("M500 280C540 180 660 130 750 135C860 150 930 230 945 280C930 340 860 410 750 425C660 430 540 380 500 280Z"),
                    0.72, edge: 30, tone: .fabric, low: 0.45)
        let spikes: [(Double, Double)] = [(640, 190), (750, 180), (850, 220), (640, 370), (750, 380), (850, 340)]
        for (x, y) in spikes { spike(canvas, style, x, y, 32) }
    }

    /// Cross spike: rubber all over the forefoot, big spike seats and chevrons at the heel.
    private static let crossSpikeTread = Tread(
        outline: Outline(heel: 130, waistTop: 95, waistBottom: 80, fore: 190, toe: 0.3)
    ) { canvas, style in
        canvas.puff(SVGPath.path("M460 200C560 190 640 100 760 105C880 120 940 220 950 280C940 340 880 440 760 455C640 460 560 370 460 360Z"),
                    0.6, edge: 30, tone: .rubber, low: 0.4)
        let spikes: [(Double, Double)] = [(610, 185), (750, 150), (875, 225), (610, 375), (750, 410), (875, 335)]
        for (x, y) in spikes { spike(canvas, style, x, y, 46) }
        for i in 0..<4 {
            let x: Double = 100 + Double(i) * 75
            pad(canvas, style, [(x, 180), (x + 40, 180), (x + 85, 280), (x + 40, 380), (x, 380), (x + 45, 280)])
        }
    }

    /// Light trail: many small triangular studs.
    private static let trailLightTread = Tread(
        outline: Outline(heel: 140, waistTop: 105, waistBottom: 90, fore: 165, toe: 0.4),
        profile: "M30 640C40 590 150 590 230 620C300 680 420 660 520 640C700 690 900 700 970 770L970 800L940 860L914 860L885 800L885 800L855 860L829 860L799 800L799 800L769 860L744 860L714 800L714 800L684 860L658 860L628 800L628 800L598 860L573 860L543 800L543 800L513 860L487 860L457 800L457 800L427 860L402 860L372 800L372 800L342 860L316 860L286 800L286 800L256 860L231 860L201 800L201 800L171 860L145 860L115 800L115 800L86 860L60 860L30 800Z"
    ) { canvas, style in
        for column in 0..<9 {
            let x: Double = 120 + Double(column) * 95
            let rows = column == 3 || column == 4 ? 2 : column == 8 ? 1 : 3
            for row in 0..<rows {
                let y: Double = 280 + (Double(row) - Double(rows - 1) / 2) * 92
                dot(canvas, style, x, y, 38, sides: 3, turn: column < 3 ? .pi : 0)
            }
        }
    }

    /// Rugged trail: huge blocks stick out all around the sole, fat chevrons inside, giant teeth in profile.
    private static let trailRuggedTread = Tread(
        outline: Outline(heel: 150, waistTop: 140, waistBottom: 135, fore: 170, toe: 0.55, start: 90, end: 910),
        profile: "M30 590L970 590L970 690L970 690L940 885L830 885L800 690L750 690L720 885L610 885L580 690L530 690L500 885L390 885L360 690L310 690L280 885L170 885L140 690L30 690Z"
    ) { canvas, style in
        for i in 0..<4 {
            let x: Double = 130 + Double(i) * 205
            block(canvas, style, x, 25, 125, 135)
            block(canvas, style, x, 400, 125, 135)
        }
        block(canvas, style, 25, 215, 110, 130)
        block(canvas, style, 875, 215, 110, 130)
        for i in 0..<3 {
            let x: Double = 240 + Double(i) * 205
            pad(canvas, style, [(x, 175), (x + 80, 175), (x + 170, 280), (x + 80, 385), (x, 385), (x + 90, 280)])
        }
    }

    /// Mid-height trail: round lugs along the edges, the high ankle collar shows in profile.
    private static let trailHighTread = Tread(
        outline: Outline(heel: 140, waistTop: 105, waistBottom: 95, fore: 180, toe: 0.55, start: 70, end: 950),
        profile: "M40 520Q180 555 320 520L340 650C480 700 820 690 970 770L970 800L939 865L846 865L815 800L815 800L784 865L691 865L660 800L660 800L629 865L536 865L505 800L505 800L474 865L381 865L350 800L350 800L319 865L226 865L195 800L195 800L164 865L71 865L40 800Z"
    ) { canvas, style in
        let edge: [(Double, Double)] = [(180, 100), (310, 100), (440, 70), (580, 110), (710, 135), (830, 115)]
        for (x, dy) in edge {
            dot(canvas, style, x, 280 - dy, 46)
            dot(canvas, style, x, 280 + dy, 46)
        }
        for i in 0..<6 {
            let x: Double = 130 + Double(i) * 130
            pad(canvas, style, [(x, 225), (x + 55, 225), (x + 95, 280), (x + 55, 335), (x, 335), (x + 40, 280)])
        }
    }

    private static let winterOutline = Outline(heel: 175, waistTop: 145, waistBottom: 130, fore: 210, toe: 0.6,
                                               start: 185, end: 965)

    /// Winter: dark sole full of large metal studs, the gaiter collar peeks out behind the heel.
    private static let winterTread = Tread(outline: winterOutline, ring: false, behind: .gaiter) { canvas, style in
        let path = outline(winterOutline)
        canvas.puff(path, 0.62, edge: 60, tone: .rubber, low: 0.3)
        drawRim(canvas, style, path, width: 50)
        let studs: [(Double, Double)] = [(290, 190), (290, 370), (440, 280), (580, 200), (580, 360), (730, 140),
                                         (730, 280), (730, 420), (870, 200), (870, 360)]
        for (x, y) in studs where x < 400 || x > 800 { spike(canvas, style, x, y, 40) }
        // A large snowflake in the middle marks the winter sole.
        for i in 0..<6 {
            canvas.at(575, 280, angle: Double(i) / 6 * 2 * .pi) {
                canvas.rope(PictureCanvas.line([(0, 0), (175, 0)]), width: 36, 1, tone: .white, low: 0.6)
                canvas.rope(PictureCanvas.line([(150, -55), (100, 0), (150, 55)]), width: 28, 1, tone: .white, low: 0.6)
            }
        }
    }
}
