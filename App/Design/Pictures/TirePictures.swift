import CoreGraphics

enum TirePictures {
    static let all: [Picture] = [roadTire, gravelTire, mountainTire, studTire, innerTube, sealant, valve]

    private static func tire(_ id: String, _ colorways: [Tone], width: Double = 400, height: Double = 400,
                             material: PictureMaterial = .rubber,
                             _ draw: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void) -> Picture {
        Picture(id: id, group: .tires, colorways: colorways,
                side: PictureDrawing(width: width, height: height, relief: 0.8, material: material, draw: draw))
    }

    /// Slick ring; the raised crown flattens with wear.
    private static let roadTire = tire("part.roadTire", [.gum, .red, .white]) { canvas, style in
        canvas.rope(PictureCanvas.circle(200, 200, 170), width: 44, 0.75)
        canvas.stroke(PictureCanvas.circle(200, 200, 156), width: 16, 0.75, tone: style.tone)
        let crown: Double = 1 - 0.3 * min(style.wear, 1)
        canvas.stroke(PictureCanvas.circle(200, 200, 182), width: 12, crown, marker: style.wear > 0.86)
    }

    /// Straight tread strip with many small knobs.
    private static let gravelTire = tire("part.gravelTire", [.gum, .sand, .olive]) { canvas, style in
        canvas.puff(PictureCanvas.rounded(105, 5, 190, 390, 45), 0.6, edge: 30, low: 0.3)
        canvas.box(112, 30, 30, 340, radius: 12, 0.65, tone: style.tone)
        canvas.box(258, 30, 30, 340, radius: 12, 0.65, tone: style.tone)
        for row in 0..<12 {
            let y: Double = 22 + Double(row) * 31
            let xs: [Double] = row % 2 == 0 ? [150, 190, 230] : [170, 210]
            for x in xs {
                canvas.lug([(x, y), (x + 20, y), (x + 20, y + 20), (x, y + 20)], base: 0.6, wear: style.wear)
            }
        }
    }

    /// Ring with few huge blocks that stick out of the outline.
    private static let mountainTire = tire("part.mountainTire", [.orange, .sand, .red]) { canvas, style in
        canvas.rope(PictureCanvas.circle(200, 200, 132), width: 64, 0.65)
        canvas.stroke(PictureCanvas.circle(200, 200, 112), width: 16, 0.7, tone: style.tone)
        let tip: Double = 198 - 14 * min(style.wear, 1)
        for i in 0..<10 {
            let a: Double = Double(i) / 10 * 2 * .pi
            canvas.at(200, 200, angle: a) {
                canvas.lug([(146, -32), (tip, -25), (tip, 25), (146, 32)], base: 0.6, wear: style.wear)
            }
        }
    }

    /// Arch of tyre with pointed metal spikes.
    private static let studTire = tire("part.studTire", [.blue, .red, .white], width: 420, height: 270) { canvas, style in
        var arc: [(Double, Double)] = []
        for i in 0...48 {
            let a: Double = .pi + Double(i) / 48 * .pi
            arc.append((210 + cos(a) * 135, 225 + sin(a) * 135))
        }
        canvas.rope(PictureCanvas.line(arc), width: 72, 0.65)
        var stripe: [(Double, Double)] = []
        for i in 0...48 {
            let a: Double = .pi + Double(i) / 48 * .pi
            stripe.append((210 + cos(a) * 118, 225 + sin(a) * 118))
        }
        canvas.stroke(PictureCanvas.line(stripe), width: 18, 0.7, tone: style.tone)
        for i in 0..<9 {
            let a: Double = .pi + Double(i) / 8 * .pi
            canvas.at(210, 225, angle: a) {
                canvas.box(160, -22, 16, 44, radius: 6, 0.85, tone: .steel)
                canvas.polygon([(172, -15), (210, 0), (172, 15)], 1, tone: .alu)
            }
        }
    }

    /// Thin tube coiled twice, long valve pointing to the middle.
    private static let innerTube = tire("part.innerTube", [.black, .red, .blue]) { canvas, style in
        canvas.rope(PictureCanvas.ellipse(182, 212, 160, 150), width: 30, 0.75, tone: style.tone)
        canvas.rope(PictureCanvas.ellipse(218, 200, 160, 142), width: 30, 0.9, tone: style.tone)
        canvas.box(186, 56, 28, 116, radius: 6, 0.95, tone: .alu)
        canvas.box(174, 92, 52, 20, radius: 5, 1, tone: .steel)
        canvas.box(178, 160, 44, 30, radius: 8, 1, tone: .alu)
    }

    /// Squeeze bottle with slanted nozzle and two large drops.
    private static let sealant = tire("part.sealant", [.green, .orange, .plum], material: .metal) { canvas, style in
        canvas.puff(SVGPath.path("M50 185Q50 140 105 125L105 100L185 100L185 125Q240 140 240 185L240 360Q240 390 210 390L80 390Q50 390 50 360Z"),
                    0.8, edge: 40, tone: .white, low: 0.3)
        canvas.box(50, 215, 190, 110, 0.85, tone: style.tone)
        canvas.box(100, 70, 90, 45, radius: 8, 0.9, tone: .black)
        canvas.polygon([(122, 72), (168, 72), (245, 8), (268, 26)], 0.95, tone: .black)
        drop(canvas, 325, 105, 34, style.tone)
        drop(canvas, 320, 265, 52, style.tone)
    }

    /// Slim metal Presta stem with thread, knurled tip nut, lock ring and rubber base on a piece of tube.
    private static let valve = tire("part.valve", [.alu, .red, .blue], width: 220, material: .metal) { canvas, style in
        canvas.puff(PictureCanvas.rounded(2, 344, 216, 52, 26), 0.6, edge: 22, tone: .rubber)
        canvas.puff(SVGPath.path("M28 350Q45 310 80 306L140 306Q175 310 192 350Q110 335 28 350Z"), 0.8, edge: 14,
                    tone: .black)
        canvas.puff(PictureCanvas.rounded(91, 80, 38, 232, 6), 0.8, edge: 14, tone: .alu, low: 0.5)
        for i in 0..<9 {
            let y: Double = 128 + Double(i) * 15
            canvas.stroke(PictureCanvas.line([(93, y), (127, y + 5)]), width: 5, 0.5, tone: .steel)
        }
        canvas.box(60, 268, 100, 34, radius: 7, 1, tone: style.tone)
        for x in [88.0, 132] {
            canvas.stroke(PictureCanvas.line([(x, 273), (x, 297)]), width: 5, 0.6, tone: .calm)
        }
        canvas.box(101, 48, 18, 36, radius: 3, 0.7, tone: .steel)
        canvas.box(76, 32, 68, 42, radius: 12, 0.95, tone: style.tone)
        for i in 0..<5 {
            let x: Double = 87 + Double(i) * 11.5
            canvas.stroke(PictureCanvas.line([(x, 38), (x, 68)]), width: 5, 0.5, tone: .calm)
        }
        canvas.box(103, 6, 14, 30, radius: 6, 0.8, tone: .alu)
    }

    private static func drop(_ canvas: PictureCanvas, _ x: Double, _ y: Double, _ r: Double, _ tone: Tone) {
        canvas.polygon([(x - r * 0.9, y - r * 0.45), (x, y - r * 2.2), (x + r * 0.9, y - r * 0.45)], 0.8, tone: tone)
        canvas.puff(PictureCanvas.circle(x, y, r), 0.9, edge: r * 0.7, tone: tone, low: 0.45)
    }
}
