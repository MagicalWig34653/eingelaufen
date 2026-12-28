import CoreGraphics

/// Hiking, cycling and indoor shoes, side view with the toe to the right.
enum OtherShoePictures {
    static let all: [Picture] = [hikingBoot, roadCycling, offroadCycling, indoor]

    private static func shoe(_ id: String, _ colorways: [Tone],
                             _ draw: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void) -> Picture {
        Picture(id: id, group: .otherShoes, colorways: colorways,
                side: PictureDrawing(width: 1040, height: 600, material: .foam, draw: draw))
    }

    private static let hikingBoot = shoe("shoe.hikingBoot", [.leather, .olive, .blue]) { boot($0, $1) }
    private static let roadCycling = shoe("shoe.roadCycling", [.red, .white, .petrol]) { road($0, $1) }
    private static let offroadCycling = shoe("shoe.offroadCycling", [.olive, .orange, .blue]) { offroad($0, $1) }
    private static let indoor = shoe("shoe.indoor", [.blue, .white, .red]) { court($0, $1) }

    private static func boot(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let depth = 52 * (1 - 0.55 * min(style.wear, 1))
        for i in 0..<8 {
            let x = 130 + Double(i) * 105
            let y: Double = i == 7 ? 502 : 522
            canvas.lug([(x, y), (x + 88, y), (x + 68, y + depth), (x + 14, y + depth)], base: 0.5, wear: style.wear,
                       tone: .rubber)
        }
        let upper = SVGPath.path("M150 450C135 340 170 250 160 130C155 65 190 45 240 45C300 45 370 55 420 40C455 35 470 55 472 90L495 190C540 250 620 280 720 300C850 315 960 350 962 450Z")
        canvas.puff(upper, 0.74, edge: 60, tone: style.tone)
        canvas.clip(upper) {
            canvas.puff(SVGPath.path("M810 300C900 320 980 370 985 460L790 460C785 400 795 340 810 300Z"), 0.9, edge: 30,
                        tone: .rubber, low: 0.6)
            canvas.puff(SVGPath.path("M120 460L120 290C220 300 290 380 300 460Z"), 0.88, edge: 30, tone: .calm, low: 0.6)
        }
        canvas.rope(SVGPath.path("M178 70C260 85 370 80 455 60"), width: 54, 1, tone: .fabric, low: 0.6)
        for i in 0..<5 {
            let x = 440 + Double(i) * 44, y = 120 + Double(i) * 45
            canvas.disk(x + 20, y, 17, 0.5, tone: .alu)
            canvas.rope(PictureCanvas.line([(x - 70, y - 5), (x + 20, y)]), width: 20, 0.95, tone: .fabric, low: 0.6)
        }
        canvas.puff(SVGPath.path("M135 440L965 440C985 470 970 520 930 530L160 535C130 520 125 470 135 440Z"), 0.95,
                    edge: 30, tone: .sand, low: 0.45)
    }

    private static func road(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let upper = SVGPath.path("M140 430C120 340 140 260 180 215C200 190 235 195 255 225C300 285 380 275 440 235C460 205 510 205 535 235C610 310 720 335 820 350C920 368 990 390 995 425C900 450 700 470 560 470L180 450Z")
        canvas.puff(upper, 0.74, edge: 60, tone: style.tone)
        canvas.puff(SVGPath.path("M140 440C300 465 420 470 560 470C720 470 880 450 1000 420C1005 445 990 455 960 462C820 495 700 505 560 505C400 505 250 485 145 470Z"),
                    0.95, edge: 18, tone: .black, low: 0.5)
        canvas.box(150, 470, 100, 42, radius: 12, 0.8, tone: .rubber)
        // Three-bolt cleat standing clear of the flat sole.
        let drop = 62 * (1 - 0.3 * min(style.wear, 1))
        canvas.lug([(585, 498), (810, 488), (770, 498 + drop), (625, 500 + drop)], base: 0.6, wear: style.wear,
                   tone: .mustard)
        for x in [590.0, 700] {
            canvas.rope(PictureCanvas.line([(x, 302 + (x - 590) * 0.35), (x - 55, 440)]), width: 42, 0.95, tone: .fabric,
                        low: 0.65)
        }
        canvas.rope(PictureCanvas.line([(545, 255), (430, 370)]), width: 20, 0.9, tone: .alu, low: 0.6)
        canvas.disk(430, 370, 66, 0.85, tone: .black)
        canvas.cog(430, 370, 44, teeth: 14, depth: 10, 1, tone: .alu)
        canvas.disk(430, 370, 20, 0.6, tone: .calm)
    }

    private static func offroad(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let depth = 56 * (1 - 0.55 * min(style.wear, 1))
        for x in [150.0, 265, 380, 710, 820] {
            let y: Double = x > 800 ? 500 : 525
            canvas.lug([(x, y), (x + 86, y - 6), (x + 70, y + depth), (x + 30, y + depth)], base: 0.5, wear: style.wear,
                       tone: .rubber)
        }
        let upper = SVGPath.path("M145 450C125 340 135 220 185 165C215 140 250 160 265 190C310 240 380 230 430 180C455 150 500 160 520 190C590 280 700 300 800 320C910 340 975 380 975 450Z")
        canvas.puff(upper, 0.74, edge: 60, tone: style.tone)
        let sole = SVGPath.path("M135 430C300 455 700 450 975 420C1000 470 960 525 900 530L690 540L660 500L500 500L470 545L170 545C130 525 120 470 135 430Z")
        canvas.puff(sole, 0.92, edge: 24, tone: .rubber, low: 0.45)
        // Recessed two-bolt cleat inside the tread.
        canvas.box(520, 490, 120, 32, radius: 8, 0.7 - 0.2 * min(style.wear, 1), tone: .alu, marker: style.wear > 0.86)
        for (x, y) in [(330.0, 250.0), (545, 240), (690, 315)] {
            canvas.rope(PictureCanvas.line([(x, y), (x + 40, 430)]), width: 46, 0.96, tone: .fabric, low: 0.65)
            canvas.box(x - 14, y + 50, 52, 36, radius: 8, 1, tone: .alu)
        }
        canvas.puff(SVGPath.path("M850 340C930 360 990 400 985 450L850 455Z"), 0.9, edge: 20, tone: .calm, low: 0.6)
    }

    private static func court(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let upper = SVGPath.path("M110 440C95 370 110 300 150 275C180 260 220 285 260 305C320 325 370 300 420 265C445 248 480 255 500 280C600 345 720 355 830 362C930 372 975 410 970 440Z")
        canvas.puff(upper, 0.74, edge: 50, tone: style.tone)
        canvas.clip(upper) {
            canvas.puff(SVGPath.path("M760 340C900 340 990 390 990 460L740 460C780 420 790 380 760 340Z"), 0.9, edge: 26,
                        tone: .white, low: 0.6)
            canvas.puff(SVGPath.path("M90 250C180 270 250 350 250 460L90 460Z"), 0.86, edge: 26, tone: .white, low: 0.6)
        }
        canvas.rope(SVGPath.path("M250 420C400 340 560 440 760 370"), width: 30, 0.95, tone: .white, low: 0.6)
        for i in 0..<4 {
            let x = 500 + Double(i) * 55, y = 285 + Double(i) * 18
            canvas.rope(PictureCanvas.line([(x - 8, y - 6), (x + 20, y + 32)]), width: 22, 1, tone: .fabric, low: 0.6)
        }
        let thickness = 80 - 22 * min(style.wear, 1)
        canvas.puff(SVGPath.path("M105 430L930 430C990 390 1010 420 990 460C975 485 960 495 920 500L130 500C100 490 95 455 105 430Z"),
                    0.95, edge: 22, tone: .gum, low: 0.45)
        canvas.box(130, 440 + thickness * 0.55, 800, thickness * 0.3, radius: 10, 0.6, tone: .gum,
                   marker: style.wear > 0.86)
        canvas.stroke(SVGPath.path("M120 438L940 438"), width: 14, 0.4, tone: .white)
    }
}
