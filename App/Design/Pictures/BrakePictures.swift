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

    private static let caliperTwo = brake("part.caliperTwo", [.black, .red, .gold]) { canvas, style in
        discRotor(canvas)
        canvas.at(285, 122, angle: 0.78) {
            canvas.puff(PictureCanvas.rounded(-112, -70, 224, 140, 46), 1, edge: 30, tone: style.tone, low: 0.45)
            piston(canvas, -52, 0, 42)
            piston(canvas, 52, 0, 42)
        }
        banjo(canvas, x: 340, y: 90, endX: 390, endY: 10)
    }

    private static let caliperFour = brake("part.caliperFour", [.black, .red, .petrol]) { canvas, style in
        discRotor(canvas)
        canvas.at(262, 140, angle: 0.78) {
            canvas.puff(PictureCanvas.rounded(-112, -112, 224, 224, 56), 1, edge: 30, tone: style.tone, low: 0.45)
            for x in [-52.0, 52] {
                for y in [-52.0, 52] { piston(canvas, x, y, 44) }
            }
        }
        banjo(canvas, x: 372, y: 208, endX: 390, endY: 80)
    }

    /// Whole rotor, lower left of the picture, for a caliper to sit on.
    private static func discRotor(_ canvas: PictureCanvas) {
        canvas.disk(172, 228, 168, 0.55, tone: .alu)
        canvas.hole(172, 228, 118)
        for i in 0..<6 {
            let a = Double(i) / 6 * 2 * .pi
            canvas.rope(PictureCanvas.line([(172, 228), (172 + cos(a) * 130, 228 + sin(a) * 130)]), width: 22, 0.55,
                        tone: .alu, low: 0.4)
        }
        for i in 0..<16 {
            let a = Double(i) / 16 * 2 * .pi
            canvas.hole(172 + cos(a) * 144, 228 + sin(a) * 144, 10)
        }
        canvas.disk(172, 228, 46, 0.8, tone: .steel)
        canvas.hole(172, 228, 18)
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
        // The wheel seen from the front, two long slim arms pinching its rim.
        canvas.puff(PictureCanvas.rounded(126, 110, 68, 130, 32), 0.7, edge: 30, tone: .rubber, low: 0.3)
        canvas.puff(PictureCanvas.rounded(132, 228, 56, 90, 8), 0.85, edge: 10, tone: .white, low: 0.5)
        canvas.stroke(PictureCanvas.line([(160, 315), (160, 392)]), width: 14, 0.6, tone: .steel)
        for (top, bottom) in [(62.0, 88.0), (258, 232)] {
            canvas.rope(PictureCanvas.line([(top, 92), (bottom, 358)]), width: 32, 0.85, tone: style.tone)
            canvas.disk(bottom, 358, 28, 0.95, tone: .steel)
            canvas.disk(bottom, 358, 11, 0.6, tone: .alu)
        }
        canvas.box(80, 244, 52, 40, radius: 9, 1, tone: .calm)
        canvas.box(188, 244, 52, 40, radius: 9, 1, tone: .calm)
        // Curved noodle pipe into one arm, the bare cable across to the other.
        canvas.rope(SVGPath.path("M310 8C190 0 150 30 130 92"), width: 20, 0.95, tone: .alu)
        canvas.stroke(PictureCanvas.line([(130, 92), (258, 92)]), width: 10, 0.8, tone: .steel)
        canvas.disk(62, 92, 20, 1, tone: .steel)
        canvas.disk(258, 92, 20, 1, tone: .steel)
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
