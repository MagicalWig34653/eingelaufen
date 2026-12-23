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

    private static let rotorWave = brake("part.rotorWave", [.red, .blue, .gold]) { canvas, style in
        var points: [(Double, Double)] = []
        for i in 0..<144 {
            let a: Double = Double(i) / 144 * 2 * .pi
            let r: Double = 172 + 22 * cos(a * 9)
            points.append((200 + cos(a) * r, 200 + sin(a) * r))
        }
        canvas.fill(PictureCanvas.line(points, closed: true), 0.9 - 0.3 * min(style.wear, 1))
        canvas.hole(200, 200, 122)
        for i in 0..<9 {
            let a: Double = Double(i) / 9 * 2 * .pi
            canvas.hole(200 + cos(a) * 158, 200 + sin(a) * 158, 16)
        }
        if style.wear > 0.86 {
            canvas.stroke(PictureCanvas.circle(200, 200, 135), width: 16, 0.6, marker: true)
        }
        for i in 0..<4 {
            let a: Double = Double(i) / 4 * 2 * .pi
            canvas.at(200, 200, angle: a) {
                canvas.stroke(SVGPath.path("M40 0Q110 -10 110 75"), width: 30, 0.75, tone: .alu)
            }
        }
        canvas.puff(PictureCanvas.circle(200, 200, 72), 0.95, edge: 16, tone: style.tone, low: 0.5)
        var star: [(Double, Double)] = []
        for i in 0..<24 {
            let a: Double = Double(i) / 24 * 2 * .pi
            let r: Double = i % 2 == 0 ? 50 : 32
            star.append((200 + cos(a) * r, 200 + sin(a) * r))
        }
        canvas.hole(PictureCanvas.line(star, closed: true))
    }

    // MARK: Calipers

    private static let caliperTwo = brake("part.caliperTwo", [.steel, .red, .gold], width: 320) { canvas, style in
        for y in [95.0, 265] {
            canvas.puff(PictureCanvas.rounded(8, y - 30, 100, 60, 20), 0.6, edge: 12, tone: .alu)
            canvas.hole(42, y, 15)
        }
        canvas.rope(SVGPath.path("M190 330Q200 385 300 385"), width: 24, 0.8, tone: .black)
        canvas.puff(PictureCanvas.rounded(75, 25, 210, 320, 90), 0.75, edge: 30, tone: style.tone, low: 0.3)
        for y in [115.0, 255] { piston(canvas, 180, y, 62) }
    }

    private static let caliperFour = brake("part.caliperFour", [.black, .red, .petrol], width: 440,
                                           height: 280) { canvas, style in
        canvas.rope(SVGPath.path("M405 100Q440 60 420 15"), width: 22, 0.8, tone: .black)
        for x in [75.0, 325] {
            canvas.puff(PictureCanvas.rounded(x, 170, 50, 100, 18), 0.6, edge: 10, tone: .alu)
            canvas.hole(x + 25, 240, 13)
        }
        canvas.puff(SVGPath.path("M10 85Q220 -15 430 85L430 190Q220 145 10 190Z"), 0.75, edge: 28,
                    tone: style.tone, low: 0.3)
        piston(canvas, 70, 128, 38)
        piston(canvas, 164, 104, 44)
        piston(canvas, 272, 104, 44)
        piston(canvas, 368, 128, 38)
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
        for x in [45.0, 225] {
            canvas.puff(PictureCanvas.rounded(x, 85, 50, 290, 22), 0.75, edge: 16, tone: style.tone, low: 0.35)
            canvas.disk(x + 25, 362, 34, 0.9, tone: .steel)
            canvas.disk(x + 25, 362, 13, 0.6, tone: .alu)
        }
        canvas.box(90, 215, 52, 40, radius: 8, 1, tone: .rubber)
        canvas.box(178, 215, 52, 40, radius: 8, 1, tone: .rubber)
        canvas.rope(SVGPath.path("M70 105C65 40 100 25 170 35"), width: 26, 0.95, tone: .alu)
        canvas.stroke(PictureCanvas.line([(165, 35), (250, 105)]), width: 11, 0.8, tone: .steel)
        canvas.disk(250, 110, 24, 1, tone: .steel)
        canvas.rope(PictureCanvas.line([(170, 35), (300, 15)]), width: 24, 0.8, tone: .black)
    }

    // MARK: Pads

    private static let discPad = brake("part.discPad", [.steel, .red, .gold], width: 320) { canvas, style in
        canvas.puff(PictureCanvas.rounded(122, 5, 76, 140, 24), 0.55, edge: 10, tone: style.tone, low: 0.35)
        canvas.hole(160, 45, 20)
        canvas.puff(SVGPath.path("M15 160Q15 105 80 105L240 105Q305 105 305 160L305 285Q160 440 15 285Z"), 0.6,
                    edge: 16, tone: style.tone, low: 0.35)
        let wear: Double = min(style.wear, 1)
        canvas.puff(SVGPath.path("M55 150L265 150L265 275Q160 380 55 275Z"), 0.95 - 0.3 * wear, edge: 20,
                    tone: .calm, low: 0.45, marker: style.wear > 0.86)
        canvas.stroke(PictureCanvas.line([(160, 150), (160, 325)]), width: 16, 0.45 + 0.2 * wear, tone: .black)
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
        canvas.puff(PictureCanvas.circle(x, y, r * 0.8), 1, edge: r * 0.25, tone: .white, low: 0.6)
        canvas.disk(x, y, r * 0.3, 0.7, tone: .steel)
    }
}
