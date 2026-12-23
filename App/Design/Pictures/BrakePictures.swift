import CoreGraphics

enum BrakePictures {
    static let all: [Picture] = [rotorRound, rotorWave, caliperTwo, caliperFour, rimBrake, vBrake, discPad, rimPad]

    private static func brake(_ id: String, _ colorways: [Tone], width: Double = 400, height: Double = 400,
                              _ draw: @escaping @Sendable (PictureCanvas, PictureStyle) -> Void) -> Picture {
        Picture(id: id, group: .brakes, colorways: colorways,
                side: PictureDrawing(width: width, height: height, relief: 0.8, draw: draw))
    }

    // MARK: Rotors

    private static let rotorRound = brake("part.rotorRound", [.black, .red, .gold]) { canvas, style in
        canvas.disk(200, 200, 192, 0.9 - 0.3 * min(style.wear, 1))
        canvas.hole(200, 200, 140)
        for i in 0..<18 {
            let a: Double = Double(i) / 18 * 2 * .pi
            canvas.hole(200 + cos(a) * 167, 200 + sin(a) * 167, 11)
        }
        if style.wear > 0.86 {
            canvas.stroke(PictureCanvas.circle(200, 200, 184), width: 12, 0.6, marker: true)
        }
        for i in 0..<6 {
            let a: Double = Double(i) / 6 * 2 * .pi
            canvas.stroke(PictureCanvas.line([(200, 200), (200 + cos(a) * 148, 200 + sin(a) * 148)]),
                          width: 26, 0.75, tone: .alu)
        }
        canvas.puff(PictureCanvas.circle(200, 200, 76), 0.95, edge: 16, tone: style.tone, low: 0.5)
        for i in 0..<6 {
            let a: Double = (Double(i) + 0.5) / 6 * 2 * .pi
            canvas.hole(200 + cos(a) * 50, 200 + sin(a) * 50, 12)
        }
        canvas.hole(200, 200, 24)
    }

    /// Same size and six-arm centre as the round rotor, with eleven shallow waves and slots.
    private static let rotorWave = brake("part.rotorWave", [.black, .blue, .gold]) { canvas, style in
        var points: [(Double, Double)] = []
        for i in 0..<220 {
            let a: Double = Double(i) / 220 * 2 * .pi
            let r: Double = 181 + 11 * cos(a * 11)
            points.append((200 + cos(a) * r, 200 + sin(a) * r))
        }
        canvas.fill(PictureCanvas.line(points, closed: true), 0.9 - 0.3 * min(style.wear, 1))
        canvas.hole(200, 200, 140)
        if style.wear > 0.86 {
            canvas.stroke(PictureCanvas.circle(200, 200, 162), width: 30, 0.6, marker: true)
        }
        for i in 0..<11 {
            let a: Double = Double(i) / 11 * 2 * .pi
            canvas.at(200, 200, angle: a) {
                canvas.hole(PictureCanvas.rounded(155, -26, 13, 52, 6.5))
            }
        }
        for i in 0..<6 {
            let a: Double = Double(i) / 6 * 2 * .pi
            canvas.stroke(PictureCanvas.line([(200, 200), (200 + cos(a) * 148, 200 + sin(a) * 148)]),
                          width: 26, 0.75, tone: .alu)
        }
        canvas.puff(PictureCanvas.circle(200, 200, 76), 0.95, edge: 16, tone: style.tone, low: 0.5)
        for i in 0..<6 {
            let a: Double = (Double(i) + 0.5) / 6 * 2 * .pi
            canvas.hole(200 + cos(a) * 50, 200 + sin(a) * 50, 12)
        }
        canvas.hole(200, 200, 24)
    }

    // MARK: Calipers

    private static let caliperTwo = brake("part.caliperTwo", [.black, .red, .gold], height: 300) { canvas, style in
        rotorSegment(canvas, x: 200, y: 520, radius: 300, half: 0.66)
        canvas.puff(SVGPath.path("M78 236C70 95 125 48 200 48C275 48 330 95 322 236Q200 180 78 236Z"), 0.75, edge: 30,
                    tone: style.tone, low: 0.3)
        canvas.stroke(SVGPath.path("M84 230Q200 178 316 230"), width: 12, 0.35, tone: .black)
        piston(canvas, 152, 128, 42)
        piston(canvas, 248, 128, 42)
        banjo(canvas, x: 288, y: 82, endX: 385, endY: 20)
    }

    private static let caliperFour = brake("part.caliperFour", [.black, .red, .petrol], width: 520,
                                           height: 300) { canvas, style in
        rotorSegment(canvas, x: 260, y: 900, radius: 680, half: 0.37)
        canvas.puff(SVGPath.path("M58 245C45 90 130 52 260 52C390 52 475 90 462 245Q260 170 58 245Z"), 0.75, edge: 30,
                    tone: style.tone, low: 0.3)
        canvas.stroke(SVGPath.path("M66 238Q260 168 454 238"), width: 12, 0.35, tone: .black)
        for i in 0..<4 {
            let y: Double = i == 0 || i == 3 ? 142 : 122
            piston(canvas, 125 + Double(i) * 90, y, 40)
        }
        banjo(canvas, x: 432, y: 88, endX: 505, endY: 20)
    }

    private static let rimBrake = brake("part.rimBrake", [.alu, .black, .red]) { canvas, style in
        canvas.rope(SVGPath.path("M215 75C330 75 375 180 340 285Q325 325 270 325"), width: 46, 0.75, tone: style.tone)
        canvas.rope(SVGPath.path("M250 110C120 30 30 140 55 280Q65 325 125 325"), width: 46, 0.95, tone: style.tone)
        canvas.box(95, 300, 80, 46, radius: 10, 1, tone: .black)
        canvas.box(228, 300, 80, 46, radius: 10, 1, tone: .black)
        canvas.box(184, 8, 30, 60, radius: 8, 0.8, tone: .steel)
        canvas.disk(198, 78, 40, 1, tone: .steel)
        canvas.disk(198, 78, 16, 0.6, tone: .alu)
        canvas.disk(262, 115, 18, 1, tone: .steel)
        canvas.rope(PictureCanvas.line([(340, 175), (392, 135)]), width: 22, 0.9, tone: .steel)
    }

    private static let vBrake = brake("part.vBrake", [.black, .alu, .red], width: 320) { canvas, style in
        for x in [30.0, 238] {
            canvas.puff(PictureCanvas.rounded(x, 75, 52, 310, 24), 0.75, edge: 16, tone: style.tone, low: 0.35)
            canvas.disk(x + 26, 358, 36, 0.9, tone: .steel)
            canvas.disk(x + 26, 358, 14, 0.6, tone: .alu)
        }
        // Rim cross section between the pads.
        canvas.puff(SVGPath.path("M126 170L194 170L194 285L160 325L126 285Z"), 0.85, edge: 10, tone: .alu, low: 0.5)
        canvas.hole(PictureCanvas.rounded(144, 192, 32, 70, 10))
        canvas.box(74, 188, 50, 62, radius: 9, 1, tone: .rubber)
        canvas.box(196, 188, 50, 62, radius: 9, 1, tone: .rubber)
        // Cable housing, noodle and the bare cable across the top.
        canvas.rope(SVGPath.path("M250 6C180 0 140 20 134 48"), width: 24, 0.8, tone: .black)
        canvas.rope(SVGPath.path("M134 48C128 85 105 98 60 98"), width: 20, 0.95, tone: .alu)
        canvas.stroke(PictureCanvas.line([(60, 98), (264, 98)]), width: 12, 0.8, tone: .steel)
        canvas.disk(56, 98, 22, 1, tone: .steel)
        canvas.disk(264, 98, 22, 1, tone: .steel)
    }

    // MARK: Pads

    /// A pair of two-eared backing plates with kidney-shaped friction blocks and the spring clip.
    private static let discPad = brake("part.discPad", [.steel, .red, .gold], height: 320) { canvas, style in
        canvas.rope(SVGPath.path("M110 180L110 80C110 -5 290 -5 290 80L290 180"), width: 13, 0.6, tone: .alu)
        let wear: Double = min(style.wear, 1)
        for x in [10.0, 210] {
            canvas.at(x, 40) {
                canvas.puff(SVGPath.path("M0 130L12 118L12 55Q12 30 34 30Q56 30 56 55L56 82Q90 100 124 82L124 55Q124 30 146 30Q168 30 168 55L168 118L180 130L180 230Q180 255 155 255L25 255Q0 255 0 230Z"),
                            0.65, edge: 14, tone: style.tone, low: 0.35)
                canvas.hole(34, 58, 8)
                canvas.hole(146, 58, 8)
                canvas.puff(SVGPath.path("M18 150Q18 120 50 125Q90 148 130 125Q162 120 162 150L162 205Q162 235 130 237Q90 232 50 237Q18 235 18 205Z"),
                            0.95 - 0.25 * wear, edge: 20, tone: Tone(146, 88, 52), low: 0.45, marker: style.wear > 0.86)
                canvas.stroke(PictureCanvas.line([(90, 148), (90, 226)]), width: 10, 0.45 + 0.2 * wear, tone: .black)
            }
        }
    }

    private static let rimPad = brake("part.rimPad", [.alu, .red, .gold], width: 420, height: 240) { canvas, style in
        canvas.box(190, 8, 40, 110, radius: 8, 0.7, tone: .steel)
        canvas.box(168, 40, 84, 30, radius: 8, 0.9, tone: .alu)
        canvas.puff(SVGPath.path("M10 70Q210 140 410 70L400 160Q210 270 20 160Z"), 0.6, edge: 20,
                    tone: style.tone, low: 0.3)
        let wear: Double = min(style.wear, 1)
        canvas.puff(SVGPath.path("M28 105Q210 180 392 105L386 160Q210 250 34 160Z"), 0.95 - 0.25 * wear, edge: 18,
                    tone: .rubber, low: 0.45, marker: style.wear > 0.86)
        for i in 0..<6 {
            let x: Double = 75 + Double(i) * 52
            let dip: Double = 35 - abs(x - 210) * 0.18
            canvas.stroke(PictureCanvas.line([(x, 112 + dip), (x + 16, 162 + dip)]), width: 13,
                          0.3 + 0.45 * wear, tone: .black)
        }
    }

    // MARK: Helpers

    private static func piston(_ canvas: PictureCanvas, _ x: Double, _ y: Double, _ r: Double) {
        canvas.disk(x, y, r, 0.45, tone: .black)
        canvas.puff(PictureCanvas.circle(x, y, r * 0.82), 1, edge: r * 0.8, tone: .alu, low: 0.55)
    }

    /// Piece of a rotor around (x, y) that runs through the caliper.
    private static func rotorSegment(_ canvas: PictureCanvas, x: Double, y: Double, radius: Double, half: Double) {
        var points: [(Double, Double)] = []
        for i in 0...40 {
            let a: Double = -Double.pi / 2 - half + 2 * half * Double(i) / 40
            points.append((x + cos(a) * radius, y + sin(a) * radius))
        }
        canvas.rope(PictureCanvas.line(points), width: 62, 0.6, tone: .alu, low: 0.5)
        let step: Double = 44 / radius
        let count: Int = Int((half - 0.03) / step)
        for i in -count...count {
            let a: Double = -Double.pi / 2 + Double(i) * step
            canvas.hole(x + cos(a) * (radius - 6), y + sin(a) * (radius - 6), 11)
        }
    }

    private static func banjo(_ canvas: PictureCanvas, x: Double, y: Double, endX: Double, endY: Double) {
        let hose = CGMutablePath()
        hose.move(to: CGPoint(x: x, y: y))
        hose.addCurve(to: CGPoint(x: endX, y: endY), control1: CGPoint(x: x + 50, y: y),
                      control2: CGPoint(x: x + 25, y: endY + 20))
        canvas.rope(hose, width: 22, 0.9, tone: .black)
        canvas.disk(x, y, 25, 1, tone: .steel)
        canvas.disk(x, y, 11, 0.6, tone: .black)
    }
}
