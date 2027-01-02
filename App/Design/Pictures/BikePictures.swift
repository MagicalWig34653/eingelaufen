import CoreGraphics
import Foundation

/// Side views, front to the right. The frame set is drawn bold, the wheels only as a thin hint of their size.
enum BikePictures {
    static let all: [Picture] = [
        road, aero, endurance, climbing, timeTrial, triathlon,
        track, cyclocross, gravel, gravelSuspension, hardtail, trail,
        enduro, downhill, bmx, city, stepThrough, electric,
        cargo, folding, recumbent, tandem,
    ]

    private static let colors: [Tone] = [.red, .petrol, .mustard, .blue, .white]

    private static let road = bike("bike.road", 300, 170) { c, t in
        c.at(0, -28) {
            wheels(c, (62, 137), (238, 137), 58)
            crank(c, 134, 148, 14)
            tube(c, [(62, 137), (134, 148), (113, 70), (62, 137)], 8, t)
            tube(c, [(134, 148), (208, 92), (200, 66), (113, 70), (134, 148)], 11, t)
            curve(c, "M208 92 Q214 130 238 137", 9, t)
            tube(c, [(113, 70), (106, 47)], 7, t)
            saddle(c, 106, 46, t)
            dropBar(c, 200, 66, t)
        }
    }

    private static let aero = bike("bike.aero", 300, 170) { c, t in
        c.at(0, -28) {
            // Deep carbon rims, flat wide tubes and a full drop bar.
            wheels(c, (62, 137), (238, 137), 58)
            for x in [62.0, 238.0] { c.stroke(PictureCanvas.circle(x, 137, 47), width: 18, 0.5, tone: .black) }
            crank(c, 140, 148, 17)
            tube(c, [(62, 137), (140, 148)], 10, t)
            tube(c, [(62, 137), (116, 88)], 8, t)
            tube(c, [(140, 148), (112, 66)], 20, t)
            tube(c, [(140, 148), (204, 90)], 23, t)
            tube(c, [(114, 72), (200, 68)], 11, t)
            tube(c, [(200, 62), (209, 94)], 18, t)
            tube(c, [(209, 94), (238, 137)], 11, t)
            tube(c, [(113, 68), (107, 46)], 13, t)
            saddle(c, 107, 45, .black)
            tube(c, [(200, 64), (202, 52), (218, 52)], 8, .black)
            dropBar(c, 214, 52, .black, 10)
        }
    }

    private static let endurance = bike("bike.endurance", 300, 185) { c, t in
        c.at(0, -13) {
            // Long-distance fittings: mudguards, wide tyres, a top tube bag, two bottles.
            c.stroke(SVGPath.path("M-4 128C-2 52 112 46 126 120"), width: 10, 0.8, tone: .black)
            c.stroke(SVGPath.path("M186 100C206 56 290 62 304 130"), width: 10, 0.8, tone: .black)
            wheels(c, (60, 137), (242, 137), 58, width: 10)
            crank(c, 134, 148, 14)
            tube(c, [(60, 137), (134, 148)], 9, t)
            tube(c, [(60, 137), (125, 116)], 8, t)
            tube(c, [(134, 148), (208, 96), (194, 42)], 13, t)
            tube(c, [(194, 56), (118, 86), (134, 148)], 12, t)
            tube(c, [(194, 42), (208, 96)], 19, t)
            curve(c, "M208 96Q214 134 242 137", 10, t)
            tube(c, [(118, 86), (104, 44)], 8, t)
            saddle(c, 104, 42, t)
            dropBar(c, 196, 34, t)
            tube(c, [(194, 42), (198, 34)], 9, t)
            c.at(166, 61, angle: -0.38) { c.box(-22, -13, 44, 22, radius: 7, 1, tone: .black) }
            c.at(152, 114, angle: -1.0) { c.box(-22, -10, 44, 20, radius: 8, 1, tone: .white) }
            c.at(160, 76, angle: -0.48) { c.box(-22, -10, 44, 20, radius: 8, 1, tone: .white) }
        }
    }

    private static let climbing = bike("bike.climbing", 300, 200) { c, t in
        // The road climbs to the right; the bike stands on it, clear of any backdrop.
        c.polygon([(4, 199), (298, 133), (298, 199)], 0.2, tone: .olive)
        c.at(153, 118, angle: -0.22) {
            c.at(-150, -150) {
                // Shallow black rims, low compact frame in two colours, very long exposed seatpost.
                let accent: Tone = t == .white ? .black : .white
                for x in [64.0, 236.0] {
                    c.stroke(PictureCanvas.circle(x, 137, 56), width: 8, 0.45, tone: .black)
                    c.disk(x, 137, 6, 0.6, tone: .steel)
                }
                crank(c, 134, 148, 12)
                tube(c, [(64, 137), (134, 148), (119, 98)], 9, t)
                tube(c, [(64, 137), (119, 98)], 8, accent)
                tube(c, [(119, 98), (200, 62), (208, 88), (134, 148)], 11, t)
                tube(c, [(134, 148), (171, 118)], 14, accent)
                curve(c, "M208 88Q212 130 236 137", 10, accent)
                tube(c, [(119, 98), (101, 36)], 9, .black)
                tube(c, [(121, 104), (117, 92)], 14, accent)
                saddle(c, 101, 34, .black)
                dropBar(c, 200, 60, .black, 8)
            }
        }
    }

    private static let timeTrial = bike("bike.timeTrial", 310, 175) { c, t in
        c.at(0, -23) {
            c.puff(PictureCanvas.circle(62, 137, 54), 0.45, edge: 16, tone: .calm, low: 0.25)
            wheels(c, (62, 137), (246, 137), 58)
            crank(c, 140, 148, 19)
            tube(c, [(62, 137), (140, 148), (120, 70), (62, 137)], 11, t)
            tube(c, [(142, 144), (212, 104)], 22, t)
            tube(c, [(120, 76), (208, 84)], 14, t)
            tube(c, [(208, 82), (214, 106)], 20, t)
            tube(c, [(214, 108), (246, 137)], 14, t)
            tube(c, [(122, 80), (116, 54)], 14, t)
            saddle(c, 122, 52, t)
            curve(c, "M208 82L222 78L262 78Q284 76 288 56", 10, t)
            c.box(212, 62, 28, 10, radius: 5, 1, tone: .black)
            tube(c, [(226, 70), (226, 78)], 7, t)
        }
    }

    private static let triathlon = bike("bike.triathlon", 310, 175) { c, t in
        c.at(0, -23) {
            // No seat tube: the saddle sits on a free beam; long aero bars with arm pads.
            wheels(c, (62, 137), (246, 137), 58)
            for x in [62.0, 246.0] { c.stroke(PictureCanvas.circle(x, 137, 47), width: 16, 0.5, tone: .black) }
            crank(c, 138, 148, 18)
            tube(c, [(62, 137), (138, 148)], 13, t)
            tube(c, [(138, 148), (210, 94)], 24, t)
            tube(c, [(206, 66), (214, 98)], 20, t)
            tube(c, [(214, 100), (246, 137)], 12, t)
            curve(c, "M208 76Q170 82 112 60", 15, t)
            saddle(c, 104, 54, .black)
            tube(c, [(208, 66), (214, 48)], 8, .black)
            tube(c, [(202, 48), (232, 48)], 12, .black)
            curve(c, "M222 48L262 46Q282 44 288 26", 9, .black)
            c.box(200, 34, 30, 10, radius: 5, 1, tone: .black)
        }
    }

    private static let track = bike("bike.track", 290, 215) { c, t in
        c.at(0, -6) {
            // Steeply banked wooden velodrome, the bike riding up it.
            c.polygon([(0, 221), (290, 92), (290, 221)], 0.25, tone: .sand)
            for i in 1..<4 {
                let n = Double(i)
                c.stroke(PictureCanvas.line([(n * 62, 221), (290, 92 + n * 34)]), width: 3, 0.15, tone: .leather)
            }
            c.at(145, 118, angle: -0.42) {
                c.at(-146, -128) {
                    for x in [70.0, 222.0] {
                        c.stroke(PictureCanvas.circle(x, 137, 52), width: 5, 0.6, tone: .black)
                        c.disk(x, 137, 7, 0.7, tone: .alu)
                    }
                    for i in 0..<5 {
                        let a = Double(i) / 5 * 2 * .pi
                        c.stroke(PictureCanvas.line([(222, 137), (222 + cos(a) * 50, 137 + sin(a) * 50)]), width: 5,
                                 0.7, tone: .black)
                    }
                    c.puff(PictureCanvas.circle(70, 137, 48), 0.55, edge: 12, tone: .white, low: 0.35)
                    crank(c, 136, 146, 21)
                    tube(c, [(70, 137), (136, 146), (124, 72), (70, 137)], 11, t)
                    tube(c, [(136, 146), (198, 98), (193, 76), (124, 72)], 13, t)
                    tube(c, [(198, 98), (222, 137)], 11, t)
                    tube(c, [(124, 72), (119, 52)], 9, t)
                    saddle(c, 118, 50, .black)
                    curve(c, "M193 76L214 88Q246 90 244 108Q242 122 220 118", 11, .black)
                }
            }
        }
    }

    private static let cyclocross = bike("bike.cyclocross", 310, 175) { c, t in
        c.at(3, -23) {
            // Narrow knobbed tyres with mud room, high bottom bracket, level top tube, splayed cantilever brakes.
            for x in [62.0, 244.0] {
                c.stroke(PictureCanvas.circle(x, 137, 50), width: 4, 0.4, tone: .calm)
                c.stroke(PictureCanvas.circle(x, 137, 54), width: 8, 0.5, tone: .black, dash: [5, 9.5], cap: .butt)
                c.disk(x, 137, 6, 0.6, tone: .steel)
            }
            crank(c, 134, 124, 13)
            tube(c, [(62, 137), (134, 124), (114, 56), (62, 137)], 9, t)
            tube(c, [(134, 124), (212, 80), (207, 56), (114, 56)], 12, t)
            curve(c, "M212 80L220 104Q228 132 244 137", 10, t)
            tube(c, [(114, 56), (109, 38)], 8, t)
            saddle(c, 109, 37, .black)
            tube(c, [(207, 56), (207, 48)], 9, t)
            dropBar(c, 207, 46, .black)
            c.stroke(PictureCanvas.line([(62, 68), (112, 58)]), width: 4, 0.8, tone: .black)
            tube(c, [(88, 95), (62, 68)], 10, .alu)
            c.disk(88, 95, 7, 1, tone: .black)
            c.stroke(PictureCanvas.line([(252, 70), (210, 58)]), width: 4, 0.8, tone: .black)
            tube(c, [(222, 98), (252, 70)], 10, .alu)
            c.disk(222, 98, 7, 1, tone: .black)
        }
    }

    private static let gravel = bike("bike.gravel", 320, 170) { c, t in
        c.at(0, -28) {
            gravelGround(c, 201, 320)
            wheels(c, (60, 137), (260, 137), 56, width: 7, knob: 3)
            crank(c, 140, 146, 14)
            tube(c, [(60, 137), (140, 146)], 9, t)
            tube(c, [(60, 137), (120, 100)], 8, t)
            tube(c, [(140, 146), (222, 94), (214, 58), (116, 82), (140, 146)], 14, t)
            curve(c, "M222 94Q232 132 260 137", 12, t)
            tube(c, [(116, 82), (106, 48)], 8, t)
            saddle(c, 106, 47, t)
            curve(c, "M214 58L236 54Q250 56 254 72L274 104L250 114", 10, t)
            // Bikepacking bags: frame bag, saddle pack and handlebar roll.
            c.puff(PictureCanvas.line([(126, 88), (206, 68), (214, 94), (146, 136)], closed: true), 1, edge: 14,
                   tone: .olive, low: 0.5)
            c.puff(SVGPath.path("M104 52L38 34Q24 56 40 76L108 74Z"), 1, edge: 14, tone: .olive, low: 0.5)
            c.puff(PictureCanvas.rounded(236, 56, 46, 40, 19), 1, edge: 14, tone: .olive, low: 0.5)
        }
    }

    private static let gravelSuspension = bike("bike.gravelSuspension", 320, 175) { c, t in
        c.at(0, -23) {
            gravelGround(c, 201, 320)
            wheels(c, (60, 137), (256, 137), 56, width: 7, knob: 3)
            crank(c, 138, 146, 14)
            tube(c, [(60, 137), (138, 146)], 9, t)
            tube(c, [(60, 137), (106, 104)], 9, t)
            c.disk(112, 99, 13, 1, tone: .black)
            c.disk(112, 99, 5, 0.4, tone: .alu)
            tube(c, [(138, 146), (212, 96), (204, 62), (118, 84), (138, 146)], 13, t)
            suspensionFork(c, (212, 96), (256, 137), t)
            tube(c, [(116, 84), (106, 48)], 8, t)
            saddle(c, 106, 47, t)
            tube(c, [(204, 62), (210, 44), (236, 46)], 10, t)
            c.disk(210, 45, 10, 1, tone: .black)
            curve(c, "M236 46C262 46 262 78 248 94L234 88", 10, t)
            // Oversized coil spring on the fork and on the seat post.
            coil(c, (216, 88), (238, 122))
            coil(c, (117, 84), (108, 54))
        }
    }

    private static let hardtail = bike("bike.hardtail", 310, 180) { c, t in
        c.at(0, -18) {
            wheels(c, (58, 137), (250, 137), 56, width: 5, knob: 6)
            crank(c, 130, 148, 14)
            tube(c, [(58, 137), (130, 148), (116, 98), (58, 137)], 9, t)
            tube(c, [(130, 148), (208, 86), (200, 56), (118, 102), (130, 148)], 15, t)
            suspensionFork(c, (208, 84), (250, 137), t)
            tube(c, [(118, 100), (104, 62)], 8, t)
            saddle(c, 104, 60, t)
            tube(c, [(200, 56), (200, 40), (188, 34)], 10, t)
            tube(c, [(188, 34), (176, 34)], 15, .black)
        }
    }

    private static let trail = bike("bike.trail", 310, 180) { c, t in
        c.at(0, -18) {
            // Tour full suspension: swingarm, rocker and an upright coil shock in the open triangle.
            wheels(c, (58, 137), (252, 137), 55, width: 5, knob: 4)
            crank(c, 136, 148, 13)
            tube(c, [(58, 137), (130, 142)], 9, .black)
            tube(c, [(58, 137), (118, 100), (148, 96)], 9, .black)
            tube(c, [(136, 148), (208, 82), (202, 58), (116, 74)], 13, t)
            tube(c, [(136, 148), (116, 74)], 12, t)
            coil(c, (146, 98), (178, 70))
            c.disk(148, 97, 9, 1, tone: .alu)
            suspensionFork(c, (208, 80), (252, 137), t)
            tube(c, [(112, 72), (104, 50)], 8, t)
            saddle(c, 104, 48, t)
            tube(c, [(202, 58), (202, 42), (188, 36)], 10, t)
            tube(c, [(188, 36), (176, 36)], 15, .black)
        }
    }

    private static let enduro = bike("bike.enduro", 320, 180) { c, t in
        c.at(0, -18) {
            // High pivot: pivot high on the seat tube, the chain climbs over a very large idler wheel.
            wheels(c, (54, 137), (262, 137), 55, width: 6, knob: 6)
            tube(c, [(140, 152), (214, 90), (202, 56), (128, 60), (140, 152)], 15, t)
            tube(c, [(54, 137), (128, 84)], 17, t)
            tube(c, [(82, 120), (130, 58)], 9, t)
            tube(c, [(146, 74), (164, 96)], 18, .black)
            coil(c, (162, 93), (182, 118))
            crank(c, 142, 152, 16)
            c.disk(54, 137, 13, 0.8, tone: .steel)
            c.stroke(SVGPath.path("M54 124L122 56Q170 40 164 90L156 156"), width: 9, 0.9, tone: .black)
            c.stroke(PictureCanvas.line([(54, 149), (142, 171)]), width: 9, 0.8, tone: .black)
            c.cog(134, 84, 31, teeth: 12, depth: 8, 1, tone: .alu)
            c.disk(134, 84, 18, 1, tone: .white)
            c.disk(134, 84, 8, 0.6, tone: .black)
            suspensionFork(c, (213, 82), (262, 137), t)
            tube(c, [(128, 62), (116, 46)], 9, t)
            saddle(c, 116, 44, t)
            tube(c, [(202, 56), (204, 40), (192, 34)], 10, t)
            tube(c, [(192, 34), (180, 34)], 15, .black)
        }
    }

    private static let downhill = bike("bike.downhill", 340, 260) { c, t in
        // Steep rocky slope, the bike plunging down it.
        c.polygon([(0, 92), (340, 232), (340, 260), (0, 260)], 0.25, tone: .leather)
        for (x, y) in [(40.0, 128.0), (120, 165), (206, 204), (300, 238)] {
            c.polygon([(x - 17, y - 2), (x - 3, y - 17), (x + 18, y + 5)], 0.5, tone: .calm)
        }
        c.at(178, 100, angle: 0.39) {
        c.at(-170, -137) {
            wheels(c, (54, 137), (282, 137), 55, width: 6, knob: 6)
            crank(c, 140, 154, 14)
            tube(c, [(54, 137), (140, 146)], 14, t)
            tube(c, [(54, 137), (116, 106), (140, 120)], 10, t)
            tube(c, [(140, 152), (216, 90), (200, 64), (126, 112), (140, 152)], 17, t)
            coil(c, (116, 108), (178, 118))
            suspensionFork(c, (196, 36), (282, 137), t)
            tube(c, [(194, 52), (220, 46)], 15, .black)
            tube(c, [(212, 96), (240, 88)], 15, .black)
            tube(c, [(126, 112), (114, 94)], 9, t)
            saddle(c, 114, 92, t)
            tube(c, [(198, 40), (188, 30), (170, 30)], 11, t)
        }
        }
    }

    private static let bmx = bike("bike.bmx", 240, 175) { c, t in
        c.at(-30, -25) {
            wheels(c, (78, 152), (222, 152), 38, width: 8, knob: 3)
            crank(c, 134, 156, 17)
            tube(c, [(78, 152), (134, 156), (116, 114), (78, 152)], 9, t)
            tube(c, [(134, 156), (196, 120), (190, 96), (116, 114)], 13, t)
            tube(c, [(196, 118), (222, 152)], 11, t)
            tube(c, [(116, 114), (110, 102)], 9, t)
            saddle(c, 108, 100, t)
            tube(c, [(190, 96), (196, 80), (178, 36), (156, 36)], 10, t)
            tube(c, [(192, 68), (172, 68)], 8, t)
            tube(c, [(168, 36), (152, 36)], 16, .black)
        }
    }

    private static let city = bike("bike.city", 310, 180) { c, t in
        c.at(5, -18) {
            wheels(c, (62, 137), (238, 137), 52)
            c.stroke(SVGPath.path("M2 137C2 58 118 56 124 126"), width: 8, 0.8, tone: t)
            c.stroke(SVGPath.path("M184 112C200 62 276 64 296 122"), width: 8, 0.8, tone: t)
            crank(c, 134, 148, 14)
            tube(c, [(62, 137), (134, 148), (114, 72), (62, 137)], 8, t)
            tube(c, [(134, 148), (206, 94), (198, 66), (114, 74), (134, 148)], 11, t)
            curve(c, "M206 94Q212 130 238 137", 9, t)
            tube(c, [(10, 68), (100, 68)], 9, .black)
            tube(c, [(20, 68), (62, 137), (92, 68)], 6, .black)
            tube(c, [(114, 72), (108, 50)], 8, t)
            saddle(c, 108, 48, t)
            curve(c, "M198 66L198 44Q196 32 170 38", 10, t)
        }
    }

    private static let stepThrough = bike("bike.stepThrough", 290, 180) { c, t in
        c.at(-5, -18) {
            wheels(c, (62, 137), (238, 137), 54)
            crank(c, 134, 150, 14)
            tube(c, [(62, 137), (134, 150), (110, 76)], 10, t)
            tube(c, [(62, 137), (116, 96)], 8, t)
            curve(c, "M204 76C188 150 164 162 134 150", 15, t)
            curve(c, "M208 100C190 150 150 156 124 122", 10, t)
            tube(c, [(200, 58), (210, 98)], 14, t)
            curve(c, "M210 98Q216 132 238 137", 10, t)
            tube(c, [(110, 76), (104, 60)], 8, t)
            saddle(c, 104, 58, t)
            curve(c, "M200 58L196 36Q192 24 164 32", 10, t)
            c.box(214, 54, 46, 32, radius: 4, 0.7, tone: .sand)
        }
    }

    private static let electric = bike("bike.electric", 300, 175) { c, t in
        c.at(0, -23) {
            wheels(c, (60, 137), (240, 137), 56, width: 8)
            tube(c, [(60, 137), (134, 150), (112, 70), (60, 137)], 10, t)
            tube(c, [(114, 72), (198, 66), (210, 94)], 12, t)
            tube(c, [(142, 144), (204, 90)], 36, t)
            c.stroke(PictureCanvas.line([(154, 140), (206, 96)]), width: 5, 0.25, tone: .black)
            c.disk(136, 148, 27, 0.95, tone: .black)
            c.disk(136, 148, 13, 0.6, tone: .alu)
            curve(c, "M210 94Q216 132 240 137", 11, t)
            tube(c, [(112, 70), (106, 50)], 9, t)
            saddle(c, 106, 48, t)
            curve(c, "M198 66L198 46L178 42", 10, t)
        }
    }

    private static let cargo = bike("bike.cargo", 370, 185) { c, t in
        c.at(0, -13) {
            wheels(c, (54, 140), (326, 156), 52, frontRadius: 34)
            crank(c, 120, 154, 15)
            tube(c, [(54, 140), (120, 154), (96, 72), (54, 140)], 10, t)
            tube(c, [(120, 154), (164, 112), (96, 80)], 11, t)
            tube(c, [(120, 154), (184, 172), (292, 172), (304, 112)], 16, t)
            tube(c, [(166, 122), (156, 50)], 14, t)
            tube(c, [(156, 50), (136, 46)], 11, .black)
            tube(c, [(300, 108), (326, 156)], 12, t)
            c.puff(PictureCanvas.line([(172, 88), (298, 88), (282, 164), (188, 164)], closed: true), 0.9, edge: 14, tone: t, low: 0.45)
            c.box(168, 80, 134, 13, radius: 6, 1, tone: .sand)
            tube(c, [(96, 72), (90, 52)], 9, t)
            saddle(c, 90, 50, t)
        }
    }

    private static let folding = bike("bike.folding", 250, 190) { c, t in
        c.at(-35, -12) {
            wheels(c, (76, 156), (246, 156), 34, width: 8)
            crank(c, 138, 158, 18)
            tube(c, [(76, 156), (138, 158), (76, 156), (124, 112), (138, 158)], 9, t)
            tube(c, [(138, 154), (222, 108)], 30, t)
            c.stroke(PictureCanvas.line([(170, 120), (188, 150)]), width: 6, 0.2, tone: .black)
            c.disk(180, 133, 8, 1, tone: .alu)
            tube(c, [(222, 100), (232, 122), (246, 156)], 12, t)
            tube(c, [(138, 158), (108, 34)], 11, t)
            saddle(c, 108, 32, t)
            tube(c, [(222, 104), (208, 30)], 12, t)
            tube(c, [(208, 30), (186, 28)], 12, .black)
        }
    }

    private static let recumbent = bike("bike.recumbent", 310, 170) { c, t in
        c.at(-5, -24) {
            wheels(c, (64, 138), (238, 160), 54, frontRadius: 32)
            tube(c, [(64, 138), (140, 154), (210, 134), (278, 106)], 14, t)
            tube(c, [(210, 134), (238, 160)], 11, t)
            curve(c, "M58 54L106 130Q114 142 134 140L164 134", 22, t)
            tube(c, [(64, 138), (88, 100)], 9, t)
            crank(c, 278, 104, 21)
            tube(c, [(278, 104), (292, 74)], 8, .steel)
            tube(c, [(282, 74), (302, 74)], 11, .black)
            tube(c, [(210, 134), (190, 80), (166, 84)], 10, t)
        }
    }

    private static let tandem = bike("bike.tandem", 390, 175) { c, t in
        c.at(5, -23) {
            wheels(c, (54, 138), (326, 138), 52)
            crank(c, 122, 150, 14)
            crank(c, 214, 150, 14)
            c.stroke(PictureCanvas.line([(122, 137), (214, 137)]), width: 4, 0.7, tone: .steel)
            tube(c, [(54, 138), (122, 150), (102, 68), (54, 138)], 9, t)
            tube(c, [(122, 150), (214, 150), (194, 68), (122, 150)], 12, t)
            tube(c, [(102, 70), (288, 66), (298, 94), (214, 150)], 12, t)
            curve(c, "M298 94Q304 132 326 138", 10, t)
            tube(c, [(102, 70), (96, 46)], 8, t)
            saddle(c, 96, 45, t)
            tube(c, [(194, 70), (188, 46)], 8, t)
            saddle(c, 188, 45, t)
            curve(c, "M196 82L214 82Q230 86 224 104", 8, t)
            dropBar(c, 288, 62, t)
        }
    }

    private static func bike(_ id: String, _ width: Double, _ height: Double,
                             _ draw: @escaping @Sendable (PictureCanvas, Tone) -> Void) -> Picture {
        Picture(id: id, group: .bikes, colorways: colors,
                side: PictureDrawing(width: width, height: height, relief: 0.8, material: .metal) { canvas, style in
                    draw(canvas, style.tone)
                })
    }

    private static let tyre = Tone(118, 122, 127)

    private static func gravelGround(_ c: PictureCanvas, _ y: Double, _ width: Double) {
        for i in 0..<14 {
            let x = 12 + Double(i) * (width - 24) / 13
            c.disk(x, y - 23 + Double(i % 3) * 3, 5 + Double(i % 2) * 3, 0.4, tone: .sand)
        }
    }

    private static func wheels(_ c: PictureCanvas, _ rear: (Double, Double), _ front: (Double, Double), _ radius: Double,
                               frontRadius: Double? = nil, width: Double = 4, knob: Double = 0) {
        for (centre, r) in [(rear, radius), (front, frontRadius ?? radius)] {
            c.stroke(PictureCanvas.circle(centre.0, centre.1, r), width: width, 0.35, tone: tyre)
            if knob > 0 {
                c.stroke(PictureCanvas.circle(centre.0, centre.1, r + width / 2), width: knob, 0.3, tone: tyre,
                         dash: [4, 8], cap: .butt)
            }
            c.disk(centre.0, centre.1, 6, 0.6, tone: tyre)
        }
    }

    private static func tube(_ c: PictureCanvas, _ points: [(Double, Double)], _ width: Double, _ tone: Tone) {
        c.rope(PictureCanvas.line(points), width: width, 1, tone: tone, low: 0.55)
    }

    private static func curve(_ c: PictureCanvas, _ svg: String, _ width: Double, _ tone: Tone) {
        c.rope(SVGPath.path(svg), width: width, 1, tone: tone, low: 0.55)
    }

    private static func saddle(_ c: PictureCanvas, _ x: Double, _ y: Double, _ tone: Tone) {
        let points: [(Double, Double)] = [(x - 18, y - 7), (x + 2, y - 5), (x + 26, y - 3), (x + 25, y + 2),
                                          (x + 4, y + 4), (x - 16, y + 3)]
        c.polygon(points, 1, tone: tone)
    }

    private static func dropBar(_ c: PictureCanvas, _ x: Double, _ y: Double, _ tone: Tone, _ width: Double = 9) {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: x, y: y))
        path.addLine(to: CGPoint(x: x + 16, y: y))
        path.addCurve(to: CGPoint(x: x + 8, y: y + 30), control1: CGPoint(x: x + 40, y: y),
                      control2: CGPoint(x: x + 36, y: y + 30))
        c.rope(path, width: width, 1, tone: tone, low: 0.55)
    }

    private static func crank(_ c: PictureCanvas, _ x: Double, _ y: Double, _ r: Double) {
        c.cog(x, y, r, teeth: 18, depth: 3, 0.7, tone: .steel)
        c.stroke(PictureCanvas.line([(x, y), (x + 8, y + r + 7)]), width: 6, 0.9, tone: .alu)
        c.disk(x, y, 5, 0.5, tone: .alu)
    }

    /// Fork leg: thin stanchion, dark seal, thicker lower down to the axle.
    private static func suspensionFork(_ c: PictureCanvas, _ crown: (Double, Double), _ axle: (Double, Double), _ tone: Tone) {
        let dx: Double = axle.0 - crown.0, dy: Double = axle.1 - crown.1
        let length: Double = (dx * dx + dy * dy).squareRoot()
        c.at(crown.0, crown.1, angle: atan2(dy, dx)) {
            let seal: Double = length * 0.52
            tube(c, [(0, 0), (seal, 0)], 9, .alu)
            tube(c, [(seal + 6, 0), (length, 0)], 18, tone)
            c.box(seal - 3, -11, 7, 22, radius: 2, 1, tone: .black)
            c.box(-4, -9, 9, 18, radius: 3, 0.9, tone: .black)
            c.disk(length, 0, 6, 0.5, tone: .steel)
        }
    }

    /// Coil shock between two eyelets.
    private static func coil(_ c: PictureCanvas, _ from: (Double, Double), _ to: (Double, Double)) {
        let dx = to.0 - from.0, dy = to.1 - from.1, length = (dx * dx + dy * dy).squareRoot()
        c.at(from.0, from.1, angle: atan2(dy, dx)) {
            c.box(0, -5, length, 10, radius: 5, 0.6, tone: .steel)
            for i in 0..<6 {
                let x = 10 + Double(i) * (length - 24) / 5
                c.stroke(PictureCanvas.line([(x - 2, -11), (x + 4, 11)]), width: 5, 0.95, tone: .alu)
            }
            c.disk(0, 0, 7, 1, tone: .black)
            c.disk(length, 0, 7, 1, tone: .black)
        }
    }
}
