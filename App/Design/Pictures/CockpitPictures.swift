import CoreGraphics

enum CockpitPictures {
    static let all: [Picture] = [roadBar, flaredBar, flatBar, aeroBar, stem, headset, fork, shock]

    private static let tapes: [Tone] = [.red, .petrol, .mustard, .white, .blue]

    /// Drop bar from the front: level top, drops straight down, ends turned inwards.
    private static let roadBar = Picture(id: "part.roadBar", group: .accessories, colorways: tapes,
        side: PictureDrawing(width: 200, height: 170, relief: 0.8, material: .metal) { canvas, style in
            tube(canvas, "M45 45L155 45", 13, nil)
            for side in [1.0, -1.0] {
                canvas.at(100, 0, scaleX: side) {
                    tube(canvas, "M50 45C78 45 82 56 82 86C82 130 76 150 46 150", 17, style.tone)
                    tube(canvas, "M68 48Q84 38 82 18", 16, .black)
                }
            }
            canvas.box(82, 34, 36, 22, radius: 5, 1, tone: .black)
        })

    /// Gravel bar: short narrow top, drops spreading far outwards.
    private static let flaredBar = Picture(id: "part.flaredBar", group: .accessories, colorways: tapes,
        side: PictureDrawing(width: 220, height: 160, relief: 0.8, material: .metal) { canvas, style in
            tube(canvas, "M70 36L150 36", 14, nil)
            for side in [1.0, -1.0] {
                canvas.at(110, 0, scaleX: side) {
                    tube(canvas, "M36 36Q54 36 62 56L98 128Q102 142 82 146", 20, style.tone)
                    tube(canvas, "M44 40L46 16", 14, .black)
                }
            }
            canvas.box(94, 25, 32, 22, radius: 5, 1, tone: .black)
        })

    /// One long, almost straight tube with a grip at each end.
    private static let flatBar = Picture(id: "part.flatBar", group: .accessories, colorways: tapes,
        side: PictureDrawing(width: 220, height: 110, relief: 0.8, material: .metal) { canvas, style in
            tube(canvas, "M14 40L56 44Q70 46 80 62Q88 70 110 70Q132 70 140 62Q150 46 164 44L206 40", 13, nil)
            tube(canvas, "M14 40L52 44", 25, style.tone)
            tube(canvas, "M168 44L206 40", 25, style.tone)
            canvas.box(90, 56, 40, 30, radius: 6, 1, tone: .black)
            for x in [99.0, 121.0] { canvas.disk(x, 71, 4, 0.4, tone: .alu) }
        })

    /// Clip-on extensions from above: two prongs with bent-in tips and two arm pads.
    private static let aeroBar = Picture(id: "part.aeroBar", group: .accessories, colorways: tapes,
        side: PictureDrawing(width: 200, height: 210, relief: 0.8, material: .metal) { canvas, style in
            tube(canvas, "M14 150L186 150", 16, .black)
            for side in [1.0, -1.0] {
                canvas.at(100, 0, scaleX: side) {
                    tube(canvas, "M34 184L34 54Q34 28 12 12", 14, nil)
                    tube(canvas, "M34 66Q34 30 12 12", 18, style.tone)
                    canvas.puff(PictureCanvas.rounded(22, 122, 54, 76, 24), 1, edge: 12, tone: style.tone, low: 0.45)
                    canvas.puff(PictureCanvas.rounded(30, 132, 38, 56, 17), 0.9, edge: 10, tone: .black, low: 0.55)
                }
            }
        })

    /// Stem from the side: tall steerer clamp, angled shaft, round bar clamp with face plate.
    private static let stem = Picture(id: "part.stem", group: .accessories, colorways: [.black, .alu, .red, .gold],
        side: PictureDrawing(width: 200, height: 150, material: .metal) { canvas, style in
            tube(canvas, "M50 102L148 56", 34, style.tone)
            canvas.puff(PictureCanvas.rounded(18, 64, 52, 76, 9), 0.95, edge: 10, tone: style.tone, low: 0.4)
            canvas.disk(156, 52, 38, 0.9, tone: style.tone)
            canvas.hole(156, 52, 19)
            canvas.stroke(SVGPath.path("M160 14L160 32M160 72L160 90"), width: 5, 0.3, tone: .black)
            for y in [86.0, 118.0] {
                canvas.disk(34, y, 8, 1, tone: .steel)
                canvas.disk(34, y, 3, 0.3, tone: .black)
            }
        })

    /// Exploded headset: top cap, cone, bearing, cup, gap, lower bearing and crown race.
    private static let headset = Picture(id: "part.headset", group: .accessories, colorways: [.black, .red, .gold, .blue],
        side: PictureDrawing(width: 160, height: 220, relief: 0.8, material: .metal) { canvas, style in
            canvas.puff(PictureCanvas.ellipse(80, 24, 44, 16), 1, edge: 10, tone: style.tone, low: 0.5)
            canvas.disk(80, 22, 7, 0.4, tone: .steel)
            canvas.polygon([(60, 50), (100, 50), (114, 68), (46, 68)], 0.85, tone: style.tone)
            bearing(canvas, 92)
            canvas.puff(PictureCanvas.rounded(30, 114, 100, 26, 7), 0.95, edge: 8, tone: style.tone, low: 0.45)
            bearing(canvas, 174)
            canvas.puff(PictureCanvas.rounded(22, 192, 116, 20, 6), 0.9, edge: 7, tone: style.tone, low: 0.4)
        })

    /// Suspension fork from the front: thin steerer, wide crown, two stanchions, thick lowers, arch.
    private static let fork = Picture(id: "part.fork", group: .accessories, colorways: [.black, .orange, .petrol, .white],
        side: PictureDrawing(width: 160, height: 240, relief: 0.8, material: .metal) { canvas, style in
            canvas.box(68, 6, 24, 62, radius: 4, 0.8, tone: .alu)
            for x in [42.0, 118.0] {
                canvas.rope(PictureCanvas.line([(x, 76), (x, 148)]), width: 19, 0.85, tone: .alu)
                canvas.rope(PictureCanvas.line([(x, 138), (x, 218)]), width: 32, 1, tone: style.tone)
                canvas.disk(x, 218, 8, 0.4, tone: .steel)
            }
            canvas.puff(PictureCanvas.rounded(22, 56, 116, 32, 14), 1, edge: 9, tone: style.tone, low: 0.45)
            canvas.rope(SVGPath.path("M42 160C50 112 110 112 118 160"), width: 14, 0.95, tone: style.tone)
        })

    /// Coil shock, diagonal: two eyelets, body and a coil spring.
    private static let shock = Picture(id: "part.shock", group: .accessories, colorways: [.orange, .red, .petrol, .mustard],
        side: PictureDrawing(width: 200, height: 200, relief: 0.85, material: .metal) { canvas, style in
            canvas.at(100, 100, angle: -0.785) {
                canvas.box(-96, -12, 192, 24, radius: 8, 0.6, tone: .alu)
                canvas.box(-78, -26, 46, 52, radius: 10, 0.85, tone: .black)
                for i in 0..<6 {
                    let x = -30 + Double(i) * 18
                    canvas.rope(PictureCanvas.line([(x, -36), (x + 12, 36)]), width: 12, 1, tone: style.tone)
                }
                canvas.box(70, -34, 12, 68, radius: 4, 0.95, tone: .black)
                for x in [-106.0, 106.0] {
                    canvas.disk(x, 0, 23, 0.9, tone: .alu)
                    canvas.hole(x, 0, 10)
                }
            }
        })

    private static func tube(_ canvas: PictureCanvas, _ svg: String, _ width: Double, _ tone: Tone?) {
        canvas.rope(SVGPath.path(svg), width: width, 1, tone: tone, low: 0.45)
    }

    private static func bearing(_ canvas: PictureCanvas, _ y: Double) {
        canvas.puff(PictureCanvas.ellipse(80, y, 46, 15), 0.8, edge: 8, tone: .steel, low: 0.4)
        for i in 0..<7 {
            canvas.disk(44 + Double(i) * 12, y, 5.5, 1, tone: .alu)
        }
    }
}
