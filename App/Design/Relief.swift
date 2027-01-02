import GearCore
import SwiftUI
import UIKit

/// Rubber relief of the design template: a part is drawn as a height map (red = height, green = wear marker,
/// blue = material), then lit per pixel. Wear only reflects the share of the user's own limit, never real wear.
enum ReliefKind: String, Sendable {
    case sole, trailSole, tire, chain, pad, cassette

    /// Components carry their (localised or own) name only, so the picture is chosen from the name; decoration only.
    /// Without a share a tyre has no tread and would be a plain dark square.
    func isDrawable(ratio: Double?) -> Bool { self != .tire || ratio != nil }

    static func matching(name: String, category: SportCategory, subtype: SportSubtype?, isComponent: Bool) -> ReliefKind? {
        let lower = name.lowercased()
        if isComponent || category == .cycling {
            if lower.contains("kette") && !lower.contains("kettenblatt") { return .chain }
            if lower.contains("kassette") || lower.contains("ritzel") { return .cassette }
            if lower.contains("brems") { return .pad }
            if lower.contains("reifen") { return .tire }
        }
        if lower.contains("schuh") || subtype == .trailRunning || category == .running {
            return subtype == .trailRunning || lower.contains("trail") ? .trailSole : .sole
        }
        if category == .cycling && !isComponent && (subtype != nil || lower.contains("rad")) { return .tire }
        return nil
    }
}

struct ReliefRequest: Hashable, Sendable {
    var kind: ReliefKind
    /// Share of the own limit, capped at 1.1; `nil` = no limit, drawn without profile.
    var wear: Double?
    var pixels: Int
    var dark: Bool
}

enum ReliefRenderer {
    static func image(_ request: ReliefRequest) -> CGImage? {
        let w = request.pixels, h = request.pixels
        guard w > 8 else { return nil }
        guard let map = heightMap(request, width: w, height: h) else { return nil }
        return light(map, request: request, width: w, height: h)
    }

    // MARK: Height map

    private struct Painter {
        let context: CGContext
        let space: CGColorSpace

        func color(_ height: Double, marker: Bool = false) {
            let c = [CGFloat(min(1, max(0, height))), marker ? 1 : 0, 1, 1]
            if let color = CGColor(colorSpace: space, components: c) { context.setFillColor(color) }
        }
        /// A lug: the more of the limit is used, the flatter it gets and finally turns into the marker colour.
        func lug(_ base: Double, _ wear: Double) { color(base + (1 - base) * (1 - min(wear, 1)) + 0.05, marker: wear > 0.86) }
        func polygon(_ points: [(Double, Double)]) {
            context.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
            context.closePath()
            context.fillPath()
        }
        func circle(_ x: Double, _ y: Double, _ r: Double) { context.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
        func rounded(_ rect: CGRect, _ radius: Double) {
            context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
            context.fillPath()
        }
    }

    private static func heightMap(_ request: ReliefRequest, width: Int, height: Int) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: width * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            // Top-left origin like the template.
            context.translateBy(x: 0, y: CGFloat(height))
            context.scaleBy(x: 1, y: -1)
            let painter = Painter(context: context, space: space)
            let W = Double(width), H = Double(height)
            switch request.kind {
            case .sole, .trailSole:
                context.translateBy(x: W / 2, y: H / 2)
                context.rotate(by: 0.32)
                drawSole(painter, height: H * 0.94, wear: request.wear, trail: request.kind == .trailSole)
            case .tire: drawTire(painter, W, H, wear: request.wear)
            case .chain: drawChain(painter, W, H, wear: request.wear ?? 0)
            case .pad: drawPad(painter, W, H, wear: request.wear ?? 0)
            case .cassette: drawCassette(painter, W, H, wear: request.wear ?? 0)
            }
            return true
        }
        return drawn ? pixels : nil
    }

    private static var solePath: CGPath {
        let p = CGMutablePath()
        func curve(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ x: Double, _ y: Double) {
            p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: a, y: b), control2: CGPoint(x: c, y: d))
        }
        p.move(to: CGPoint(x: 512, y: 104))
        curve(650, 104, 732, 214, 718, 352)
        curve(708, 462, 656, 512, 656, 594)
        curve(656, 660, 694, 704, 688, 778)
        curve(680, 878, 604, 920, 512, 920)
        curve(420, 920, 344, 878, 336, 778)
        curve(330, 704, 372, 660, 370, 594)
        curve(366, 512, 316, 462, 306, 352)
        curve(292, 214, 374, 104, 512, 104)
        p.closeSubpath()
        return p
    }

    private static func drawSole(_ painter: Painter, height: Double, wear: Double?, trail: Bool) {
        let c = painter.context, s = height / 816, base = 0.36, w = wear ?? 0
        c.saveGState()
        c.translateBy(x: 0, y: -height / 2)
        c.scaleBy(x: s * 0.88, y: s)
        c.translateBy(x: -512, y: -104)
        painter.color(base + 0.2)
        c.addPath(solePath); c.fillPath()
        c.saveGState()
        c.translateBy(x: 512, y: 512)
        c.scaleBy(x: 0.93, y: 0.965)
        c.translateBy(x: -512, y: -512)
        c.addPath(solePath); c.clip()
        painter.color(base)
        c.fill(CGRect(x: 200, y: 60, width: 650, height: 900))
        if wear != nil {
            if trail {
                for r in 0..<13 {
                    for column in 0..<5 {
                        let y = Double(132 + r * 62), x = Double(348 + column * 76 + (r % 2) * 36)
                        if y > 520 && y < 650 { continue }
                        let f = 1.04 - Double(abs(column - 2)) * 0.09 - (y < 520 ? abs(y - 340) / 900 : 0.02 * Double(abs(12 - r)))
                        let u: Double = y < 520 ? 1 : -1
                        painter.lug(base, w * f)
                        painter.polygon([(x, y - 24 * u), (x + 25, y + 2 * u), (x + 25, y + 22 * u), (x, y + 2 * u),
                                         (x - 25, y + 22 * u), (x - 25, y + 2 * u)])
                    }
                }
            } else {
                func bar(_ x: Double, _ y: Double, _ width: Double, _ h: Double, _ slope: Double, _ f: Double) {
                    painter.lug(base, w * f)
                    painter.polygon([(x, y), (x + width, y + width * slope), (x + width, y + width * slope + h), (x, y + h)])
                }
                for r in 0..<9 {
                    let y = Double(126 + r * 46), f = 1.02 - abs(y - 330) / 620
                    bar(318, y - 34, 74, 27, 0.36, f - 0.12); bar(404, y - 3, 102, 27, 0.36, f)
                    c.saveGState(); c.translateBy(x: 1024, y: 0); c.scaleBy(x: -1, y: 1)
                    bar(318, y - 34, 74, 27, 0.36, f - 0.16); bar(404, y - 3, 102, 27, 0.36, f - 0.04)
                    c.restoreGState()
                }
                for r in 0..<6 {
                    let y = Double(668 + r * 42), f = 0.93 + Double(r) * 0.028
                    bar(330, y, 86, 25, -0.1, f + 0.06); bar(428, y - 10, 78, 25, -0.1, f)
                    bar(518, y - 19, 78, 25, -0.1, f - 0.1); bar(608, y - 28, 90, 25, -0.1, f - 0.2)
                }
            }
        }
        c.restoreGState()
        c.restoreGState()
    }

    private static func drawTire(_ painter: Painter, _ W: Double, _ H: Double, wear: Double?) {
        let c = painter.context, base = 0.4, T = H, cy = H / 2, p = T * 0.2
        painter.color(base)
        c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        guard let w = wear else { return }
        var i = -2
        while Double(i) * p < W + p {
            let x = Double(i) * p, n = sin(Double(i) * 2.7) * 0.04
            for side in [-1.0, 1.0] {
                c.saveGState()
                c.translateBy(x: x, y: cy)
                c.scaleBy(x: 1, y: side)
                painter.lug(base, w * (1.03 + n))
                painter.polygon([(0, T * 0.012), (p * 0.74, T * 0.012), (p * 0.98, T * 0.17), (p * 0.24, T * 0.17)])
                painter.lug(base, w * (0.84 + n))
                painter.polygon([(p * 0.3, T * 0.205), (p * 1.04, T * 0.205), (p * 1.26, T * 0.34), (p * 0.52, T * 0.34)])
                painter.lug(base, w * 0.5)
                painter.polygon([(p * 0.58, T * 0.375), (p * 1.32, T * 0.375), (p * 1.42, T * 0.48), (p * 0.68, T * 0.48)])
                c.restoreGState()
            }
            i += 1
        }
    }

    private static func drawChain(_ painter: Painter, _ W: Double, _ H: Double, wear: Double) {
        let c = painter.context, p = H * 0.74, cy = H / 2
        for k in [1, 0] {
            var i = -1
            while Double(i) * p < W + p {
                defer { i += 1 }
                if (i & 1) != k { continue }
                let x = Double(i) * p, r = H * (k == 1 ? 0.27 : 0.33)
                painter.color(k == 1 ? 0.4 : 0.72)
                painter.circle(x, cy, r); painter.circle(x + p, cy, r)
                c.fill(CGRect(x: x, y: cy - r * 0.56, width: p, height: r * 1.12))
            }
        }
        var i = -1
        while Double(i) * p < W + p {
            let x = Double(i) * p, f = wear * (0.94 + 0.1 * sin(Double(i) * 1.9 + 1))
            painter.color(0.3); painter.circle(x, cy, H * 0.2)
            painter.color(1 - 0.42 * min(f, 1), marker: f > 0.86); painter.circle(x, cy, H * 0.155)
            i += 1
        }
    }

    private static func drawPad(_ painter: Painter, _ W: Double, _ H: Double, wear: Double) {
        let u = min(W, H), x = W / 2 - u * 0.42, y = H / 2 - u * 0.42, b = u * 0.84
        painter.color(0.24)
        painter.rounded(CGRect(x: x, y: y, width: b, height: b), u * 0.17)
        for r in 0..<2 {
            for column in 0..<2 {
                painter.lug(0.3, wear * (1 + 0.06 * Double(r - column)))
                painter.rounded(CGRect(x: x + b * (0.09 + Double(column) * 0.43), y: y + b * (0.09 + Double(r) * 0.43),
                                       width: b * 0.39, height: b * 0.39), u * 0.055)
            }
        }
    }

    private static func drawCassette(_ painter: Painter, _ W: Double, _ H: Double, wear: Double) {
        let u = min(W, H), c = painter.context
        for (j, ring) in [(0.47, 20, 0.34), (0.35, 15, 0.6), (0.23, 11, 0.86)].enumerated() {
            let (radius, teeth, h) = ring
            painter.color(h)
            let points = (0..<(teeth * 4)).map { i -> CGPoint in
                let a = Double(i) / Double(teeth) / 4 * 2 * .pi
                let r = u * (radius - (i % 4 < 2 ? 0 : 0.055 * (1 - min(wear, 1) * 0.75)))
                return CGPoint(x: W / 2 + cos(a) * r, y: H / 2 + sin(a) * r)
            }
            c.addLines(between: points); c.closePath(); c.fillPath()
            painter.color(h - 0.16, marker: wear * (1.05 - Double(j) * 0.1) > 0.86)
            painter.circle(W / 2, H / 2, u * (radius - 0.075))
        }
        painter.color(0.1)
        painter.circle(W / 2, H / 2, u * 0.085)
    }

    // MARK: Lighting

    private static func light(_ map: [UInt8], request: ReliefRequest, width W: Int, height H: Int) -> CGImage? {
        let count = W * H, kind = request.kind
        let isSole = kind == .sole || kind == .trailSole
        var height = [Float](repeating: 0, count: count), marker = height, alpha = height
        for i in 0..<count {
            height[i] = Float(map[i * 4]) / 255
            marker[i] = Float(map[i * 4 + 1]) / 255
            alpha[i] = Float(map[i * 4 + 2]) / 255
        }
        if kind == .tire {
            // The tyre is a cylinder across its width.
            for y in 0..<H {
                let v = Float(y) / Float(H) * 2 - 1
                for i in 0..<W { height[y * W + i] += 0.9 * max(0, 1.06 - v * v).squareRoot() }
            }
        }
        let materials: [ReliefKind: ([Float], [Float])] = [
            .sole: ([243, 241, 237], [104, 99, 94]), .trailSole: ([243, 241, 237], [104, 99, 94]),
            .tire: ([58, 61, 63], [45, 48, 50]), .chain: ([190, 195, 198], [122, 128, 131]),
            .pad: ([92, 95, 97], [70, 74, 76]), .cassette: ([190, 195, 198], [122, 128, 131]),
        ]
        let material = request.dark ? materials[kind]!.1 : materials[kind]!.0
        let red: [Float] = request.dark ? [232, 100, 62] : [212, 80, 44]
        var base = [Float](repeating: 0, count: count * 3)
        for j in 0..<count {
            let m = marker[j]
            for z in 0..<3 { base[j * 3 + z] = material[z] * (1 - m) + red[z] * m }
        }
        let size = isSole ? Double(H) : kind == .tire ? Double(H) * 1.7 : Double(min(W, H)) * 1.4
        return ReliefLight.image(width: W, height: H, height: height, marker: marker, alpha: alpha, base: base,
                                 settings: .init(size: size, dark: request.dark, foam: isSole))
    }
}

@MainActor
private enum ReliefCache {
    static var images: [ReliefRequest: UIImage] = [:]
}

/// Square thumbnail of a part. Rendered off the main thread, cached; decoration only.
struct ReliefThumbnail: View {
    let kind: ReliefKind
    let ratio: Double?
    var side: CGFloat = 58
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var scale
    @State private var image: UIImage?

    private var request: ReliefRequest {
        ReliefRequest(kind: kind, wear: ratio.map { (min(1.1, $0) * 100).rounded() / 100 },
                      pixels: Int((side * min(2, scale)).rounded()), dark: scheme == .dark)
    }

    var body: some View {
        Group {
            if let image = image ?? ReliefCache.images[request] {
                Image(uiImage: image).resizable()
            } else {
                Color.clear
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: kind == .tire ? 14 : 0))
        .accessibilityHidden(true)
        .task(id: request) {
            let request = request
            if ReliefCache.images[request] == nil {
                let rendered = await Task.detached(priority: .userInitiated) { ReliefRenderer.image(request) }.value
                if let rendered { ReliefCache.images[request] = UIImage(cgImage: rendered) }
            }
            image = ReliefCache.images[request]
        }
    }
}
