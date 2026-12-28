import CoreGraphics

/// Saddles, seat posts and add-on parts.
enum SaddlePictures {
    static let all: [Picture] = [saddleLong, saddleShort, seatpost, dropper, cleat, computer, light, bottleCage,
                                 mudguard, battery]

    private static func part(_ id: String, _ colorways: [Tone],
                             _ draw: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void) -> Picture {
        Picture(id: id, group: .accessories, colorways: colorways,
                side: PictureDrawing(width: 200, height: 200, relief: 0.85, material: .metal, draw: draw))
    }

    private static let saddleLong = part("part.saddleLong", [.leather, .red, .blue]) { longSaddle($0, $1) }
    private static let saddleShort = part("part.saddleShort", [.petrol, .white, .orange]) { shortSaddle($0, $1) }
    private static let seatpost = part("part.seatpost", [.alu, .red, .gold]) { rigidPost($0, $1) }
    private static let dropper = part("part.dropper", [.blue, .orange, .alu]) { dropperPost($0, $1) }
    private static let cleat = part("part.cleat", [.mustard, .red, .alu]) { shoeCleat($0, $1) }
    private static let computer = part("part.computer", [.petrol, .orange, .alu]) { bikeComputer($0, $1) }
    private static let light = part("part.light", [.red, .alu, .blue]) { bikeLight($0, $1) }
    private static let bottleCage = part("part.bottleCage", [.alu, .red, .petrol]) { cage($0, $1) }
    private static let mudguard = part("part.mudguard", [.green, .alu, .orange]) { guardArc($0, $1) }
    private static let battery = part("part.battery", [.calm, .white, .blue]) { batteryPack($0, $1) }

    private static func longSaddle(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.rope(SVGPath.path("M150 100C150 135 135 140 110 140L85 140C65 138 55 115 48 92"), width: 8, 0.7,
                    tone: .steel)
        canvas.puff(SVGPath.path("M6 74C20 62 60 82 100 80C135 78 150 62 185 64C200 68 196 100 170 106C130 112 100 98 70 98C45 98 8 90 6 74Z"),
                    1, edge: 14, tone: style.tone, low: 0.45)
        canvas.stroke(SVGPath.path("M20 82C70 96 130 88 188 80"), width: 4, 0.5, tone: .black)
        canvas.box(88, 134, 36, 18, radius: 5, 0.85, tone: .calm)
    }

    private static func shortSaddle(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let shape = SVGPath.path("M84 30C88 16 112 16 116 30L124 90C130 115 185 120 188 155C190 185 150 188 100 182C50 188 10 185 12 155C15 120 70 115 76 90Z")
        canvas.puff(shape, 0.95, edge: 22, tone: style.tone, low: 0.35)
        canvas.hole(PictureCanvas.rounded(89, 55, 22, 90, 11))
        canvas.stroke(PictureCanvas.rounded(84, 50, 32, 100, 16), width: 6, 0.6, tone: .black)
        canvas.rope(SVGPath.path("M28 166C55 176 75 174 88 168"), width: 8, 1, tone: .black)
        canvas.rope(SVGPath.path("M172 166C145 176 125 174 112 168"), width: 8, 1, tone: .black)
    }

    private static func rigidPost(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.rope(PictureCanvas.line([(100, 52), (100, 188)]), width: 32, 0.9, tone: style.tone)
        canvas.box(78, 34, 44, 24, radius: 8, 0.85, tone: .calm)
        canvas.box(55, 20, 90, 18, radius: 8, 1, tone: .steel)
        canvas.rope(PictureCanvas.line([(42, 17), (158, 17)]), width: 9, 0.8, tone: .alu)
        canvas.disk(78, 46, 7, 1, tone: .alu)
        canvas.disk(122, 46, 7, 1, tone: .alu)
        for y in [150.0, 162, 174] {
            canvas.stroke(PictureCanvas.line([(90, y), (110, y)]), width: 3, 0.4, tone: .black)
        }
    }

    private static func dropperPost(_ canvas: PictureCanvas, _ style: PictureStyle) {
        // Short cable leaving the bottom.
        canvas.rope(SVGPath.path("M82 170C82 196 96 198 126 192"), width: 9, 0.8, tone: .black)
        canvas.box(122, 184, 16, 15, radius: 4, 0.9, tone: .alu)
        // Thin shiny stanchion, thick lower tube, collar.
        canvas.rope(PictureCanvas.line([(82, 40), (82, 104)]), width: 30, 0.9, tone: .alu)
        canvas.rope(PictureCanvas.line([(76, 45), (76, 92)]), width: 6, 1, tone: .white)
        canvas.box(52, 102, 60, 72, radius: 9, 0.8, tone: style.tone)
        canvas.box(44, 92, 76, 24, radius: 8, 1, tone: .black)
        // Saddle clamp with both rails.
        canvas.box(56, 30, 52, 20, radius: 6, 0.8, tone: .calm)
        canvas.box(46, 16, 72, 18, radius: 8, 0.95, tone: .steel)
        for x in [58.0, 106] {
            canvas.disk(x, 16, 9, 1, tone: .black)
            canvas.disk(x, 40, 5, 1, tone: .alu)
        }
        // Up and down arrow.
        canvas.stroke(PictureCanvas.line([(154, 62), (154, 128)]), width: 12, 0.9, tone: .calm)
        canvas.polygon([(154, 38), (174, 66), (134, 66)], 0.9, tone: .calm)
        canvas.polygon([(154, 152), (174, 124), (134, 124)], 0.9, tone: .calm)
    }

    private static func shoeCleat(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let shape = SVGPath.path("M100 14C118 14 125 34 150 50L188 140C196 166 170 172 150 164C130 188 70 188 50 164C30 172 4 166 12 140L50 50C75 34 82 14 100 14Z")
        canvas.puff(shape, 0.75, edge: 16, tone: style.tone, low: 0.35)
        for (x, y) in [(100.0, 58.0), (64, 122), (136, 122)] {
            canvas.disk(x, y, 19, 0.35, tone: .black)
            canvas.disk(x, y, 11, 0.8, tone: .steel)
            canvas.cog(x, y, 3, teeth: 6, depth: 2, 0.4, tone: .black)
        }
        let height = 1 - 0.3 * min(style.wear, 1), worn = style.wear > 0.86
        canvas.box(78, 22, 44, 16, radius: 7, height, tone: .rubber, marker: worn)
        canvas.box(62, 158, 76, 18, radius: 7, height, tone: .rubber, marker: worn)
        canvas.box(16, 136, 24, 22, radius: 7, height, tone: .rubber, marker: worn)
        canvas.box(160, 136, 24, 22, radius: 7, height, tone: .rubber, marker: worn)
    }

    private static func bikeComputer(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.box(80, 170, 40, 26, radius: 6, 0.6, tone: .calm)
        canvas.puff(PictureCanvas.rounded(44, 6, 112, 170, 22), 0.9, edge: 16, tone: style.tone, low: 0.4)
        canvas.box(56, 20, 88, 134, radius: 8, 0.45, tone: .white)
        canvas.stroke(SVGPath.path("M64 70L82 52L98 62L118 34L136 48"), width: 7, 0.55, tone: .black)
        canvas.box(62, 86, 36, 26, radius: 3, 0.55, tone: .black)
        canvas.box(104, 86, 34, 26, radius: 3, 0.55, tone: .calm)
        canvas.box(62, 120, 76, 24, radius: 3, 0.55, tone: .black)
        canvas.box(72, 160, 56, 8, radius: 4, 1, tone: .black)
    }

    private static func bikeLight(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.rope(PictureCanvas.circle(85, 148, 32), width: 15, 0.75, tone: .rubber)
        canvas.box(68, 108, 36, 20, radius: 5, 0.7, tone: .calm)
        canvas.puff(PictureCanvas.rounded(8, 48, 138, 66, 24), 0.85, edge: 22, tone: style.tone, low: 0.4)
        canvas.box(136, 34, 30, 94, radius: 8, 0.95, tone: .black)
        canvas.puff(PictureCanvas.ellipse(170, 81, 22, 42), 1, edge: 14, tone: .white, low: 0.4)
        canvas.disk(174, 81, 12, 0.6, tone: .mustard)
        canvas.box(42, 40, 36, 14, radius: 6, 1, tone: .black)
    }

    private static func cage(_ canvas: PictureCanvas, _ style: PictureStyle) {
        // Bottle held by the cage.
        canvas.puff(PictureCanvas.rounded(98, 2, 30, 20, 5), 0.6, edge: 6, tone: .black, low: 0.35)
        canvas.puff(PictureCanvas.rounded(93, 17, 40, 24, 7), 0.6, edge: 8, tone: .white, low: 0.35)
        canvas.puff(PictureCanvas.rounded(72, 32, 82, 148, 26), 0.7, edge: 34, tone: style.tone, low: 0.3)
        // Back plate with two bolts.
        canvas.rope(PictureCanvas.line([(56, 80), (56, 172)]), width: 24, 0.8, tone: .black)
        for y in [96.0, 144] {
            canvas.disk(56, y, 9, 0.95, tone: .alu)
            canvas.disk(56, y, 3.5, 0.5, tone: .calm)
        }
        // Two thick arms and the bottom cup.
        canvas.rope(SVGPath.path("M58 112C85 140 135 132 166 96C170 78 164 68 148 70"), width: 17, 1, tone: .black)
        canvas.rope(SVGPath.path("M162 174C172 145 172 120 164 98"), width: 17, 0.95, tone: .black)
        canvas.puff(SVGPath.path("M50 156Q110 180 170 156L164 184Q148 199 112 199Q70 199 56 184Z"), 0.95, edge: 12,
                    tone: .black, low: 0.45)
    }

    private static func guardArc(_ canvas: PictureCanvas, _ style: PictureStyle) {
        let arc = SVGPath.path("M12 150C10 70 50 30 105 30C160 30 195 75 192 135")
        canvas.rope(arc, width: 30, 0.9, tone: style.tone)
        canvas.stroke(arc, width: 5, 0.6, tone: .black)
        canvas.rope(PictureCanvas.line([(30, 75), (105, 170), (180, 75)]), width: 7, 0.75, tone: .steel)
        canvas.disk(105, 170, 12, 0.95, tone: .calm)
        canvas.disk(105, 170, 5, 0.4, tone: .alu)
        canvas.box(0, 144, 26, 26, radius: 5, 1, tone: .rubber)
    }

    private static func batteryPack(_ canvas: PictureCanvas, _ style: PictureStyle) {
        canvas.at(100, 100, angle: -0.75) {
            canvas.puff(PictureCanvas.rounded(-112, -36, 224, 72, 24), 0.85, edge: 22, tone: style.tone, low: 0.4)
            canvas.box(-124, -24, 22, 48, radius: 5, 0.9, tone: .black)
            canvas.box(102, -24, 22, 48, radius: 5, 0.9, tone: .black)
            canvas.box(116, -16, 12, 8, 1, tone: .gold)
            canvas.box(116, 8, 12, 8, 1, tone: .gold)
            for i in 0..<4 {
                canvas.box(-55 + Double(i) * 28, -10, 20, 20, radius: 5, 1, tone: i < 3 ? .green : .black)
            }
            canvas.disk(72, 0, 13, 0.5, tone: .alu)
        }
    }
}
