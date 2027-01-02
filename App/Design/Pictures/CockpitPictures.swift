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

    /// Gravel bar from the front: wide and low, the drops splay far outwards like a bell.
    private static let flaredBar = Picture(id: "part.flaredBar", group: .accessories, colorways: tapes,
        side: PictureDrawing(width: 260, height: 130, relief: 0.8, material: .metal) { canvas, style in
            tube(canvas, "M74 34L186 34", 15, nil)
            for side in [1.0, -1.0] {
                canvas.at(130, 0, scaleX: side) {
                    tube(canvas, "M52 34Q68 34 76 48L110 92Q118 112 92 112L70 112", 21, style.tone)
                    tube(canvas, "M58 36L64 14", 15, .black)
                }
            }
            canvas.box(110, 22, 40, 26, radius: 5, 1, tone: .black)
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

    /// Clip-on extensions in three quarter view: arm pads at the rear, base bar across, upturned tips with shifters.
    private static let aeroBar = Picture(id: "part.aeroBar", group: .accessories, colorways: tapes,
        side: PictureDrawing(width: 220, height: 240, relief: 0.8, material: .metal) { canvas, style in
            // From above: a straight base bar with its ends swept back, two long extensions, two arm cups.
            tube(canvas, "M8 232L12 196Q16 172 44 172L176 172Q204 172 208 196L212 232", 18, .black)
            tube(canvas, "M80 196L80 70Q80 40 100 14", 15, .alu)
            tube(canvas, "M140 196L140 70Q140 40 120 14", 15, .alu)
            tube(canvas, "M88 34L100 14", 22, style.tone)
            tube(canvas, "M132 34L120 14", 22, style.tone)
            canvas.box(92, 158, 36, 28, radius: 6, 0.9, tone: .steel)
            for x in [62.0, 158.0] {
                canvas.puff(PictureCanvas.ellipse(x, 142, 30, 48), 0.95, edge: 12, tone: style.tone, low: 0.45)
                canvas.puff(PictureCanvas.ellipse(x, 138, 19, 34), 0.7, edge: 16, tone: .rubber, low: 0.3)
            }
        })

    /// Stem in three quarter view: steerer collar with two pinch bolts, thick tube, four bolt face plate on a bar stub.
    private static let stem = Picture(id: "part.stem", group: .accessories, colorways: [.black, .alu, .red, .gold],
        side: PictureDrawing(width: 210, height: 160, material: .metal) { canvas, style in
            let bar: Tone = style.tone == .black ? .alu : .black
            tube(canvas, "M188 8L164 152", 30, bar)
            tube(canvas, "M56 100L158 80", 42, style.tone)
            canvas.puff(PictureCanvas.rounded(14, 62, 62, 82, 14), 0.95, edge: 11, tone: style.tone, low: 0.4)
            canvas.puff(PictureCanvas.ellipse(45, 62, 31, 13), 1, edge: 6, tone: style.tone, low: 0.6)
            canvas.fill(PictureCanvas.ellipse(45, 62, 20, 7), 0.2, tone: .black)
            for y in [94.0, 122.0] {
                canvas.disk(33, y, 10, 1, tone: .steel)
                canvas.disk(33, y, 4, 0.3, tone: .black)
            }
            canvas.box(137, 39, 60, 82, radius: 14, 0.3, tone: .black)
            canvas.puff(PictureCanvas.rounded(141, 43, 52, 74, 11), 1, edge: 8, tone: style.tone, low: 0.5)
            for (x, y) in [(153.0, 57.0), (181.0, 57.0), (153.0, 103.0), (181.0, 103.0)] {
                canvas.disk(x, y, 9, 0.8, tone: .steel)
                canvas.disk(x, y, 4, 0.3, tone: .black)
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
