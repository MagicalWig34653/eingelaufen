import CoreGraphics
import Foundation

extension PictureCanvas {
    /// Spoked wheel with rim and tyre around (x, y), used by the bikes and the wheel picture.
    /// - Parameters:
    ///   - tyre: tyre width; `knob` the height of the tread blocks (0 = slick).
    ///   - rimDepth: width of the rim (deep section wheels have a large one).
    ///   - spokes: number of spokes; 0 draws a closed disc wheel.
    func wheel(_ x: Double, _ y: Double, radius r: Double, tyre: Double = 22, knob: Double = 5, rimDepth: Double = 17,
               spokes: Int = 22, wear: Double = 0, rimTone: Tone = .steel) {
        let rim = r - tyre - rimDepth / 2
        for i in 0..<spokes {
            let a = Double(i) / Double(spokes) * 2 * .pi, k = i % 2 == 1 ? 0.35 : -0.35
            stroke(Self.line([(x + cos(a + k) * 16, y + sin(a + k) * 16), (x + cos(a) * (r - tyre), y + sin(a) * (r - tyre))]),
                   width: 3.4, 0.7, tone: .steel)
        }
        if spokes == 0 { puff(Self.circle(x, y, rim), 0.6, edge: 20, tone: .calm, low: 0.4) }
        rope(Self.circle(x, y, rim), width: rimDepth, 0.85, tone: rimTone)
        rope(Self.circle(x, y, r - tyre / 2), width: tyre, 0.9, tone: .rubber)
        if knob > 0 {
            let count = knob > 7 ? 34 : knob > 4 ? 46 : 64
            for i in 0..<count {
                let a = Double(i) / Double(count) * 2 * .pi
                at(x + cos(a) * (r - 2), y + sin(a) * (r - 2), angle: a) {
                    box(-knob, -r * 0.026, knob * 1.7, r * 0.052, 1, tone: .rubber, marker: wear > 0.86)
                }
            }
        }
        disk(x, y, 17, 0.9, tone: .alu)
        disk(x, y, 7, 0.4, tone: .steel)
    }
}

extension PictureCanvas {
    /// Side-profile symbol under a sole, for features that cannot be seen from below. Heel left, toe right.
    func profileKey(_ svg: String, tone: Tone, holes: [CGPath] = []) {
        let path = SVGPath.path(svg)
        puff(path, 1, edge: 34, tone: tone, low: 0.5)
        stroke(path, width: 16, 0.6, tone: .black)
        for cut in holes {
            hole(cut)
            stroke(cut, width: 16, 0.6, tone: .black)
        }
    }
}
