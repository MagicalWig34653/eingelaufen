import CoreGraphics

/// Colour of a material; `shade` follows the template: light tones are dimmed in the dark appearance.
struct Tone: Hashable, Sendable {
    var r: Double, g: Double, b: Double
    init(_ r: Double, _ g: Double, _ b: Double) { self.r = r; self.g = g; self.b = b }

    static let blue = Tone(104, 132, 156), olive = Tone(134, 136, 106), leather = Tone(158, 124, 92)
    static let calm = Tone(86, 90, 94), foam = Tone(242, 238, 230), rubber = Tone(66, 67, 68)
    static let alu = Tone(196, 200, 203), steel = Tone(150, 155, 159), paint = Tone(70, 88, 104)
    static let sand = Tone(190, 164, 128), fabric = Tone(52, 53, 55), plate = Tone(176, 170, 160)
    static let red = Tone(178, 74, 56), petrol = Tone(38, 116, 108), mustard = Tone(198, 156, 66)
    static let plum = Tone(120, 84, 120), white = Tone(226, 224, 218), black = Tone(48, 49, 51)
    static let gold = Tone(186, 156, 92), green = Tone(96, 130, 84), orange = Tone(204, 122, 58)
    static let gum = Tone(172, 128, 84)
}

/// Drawing surface of the picture catalogue. The same drawing code runs twice: once for the height
/// (red = height, green = wear marker, blue = material), once for the colour. Coordinates have a top-left origin.
struct PictureCanvas {
    enum Pass {
        case height
        case color(dark: Bool, base: Tone)
    }

    let context: CGContext
    let pass: Pass

    // MARK: Paint

    /// `height` 0...1 is the relief, `marker` paints the wear colour, `tone` overrides the base material.
    private func components(_ height: Double, _ marker: Bool, _ tone: Tone?) -> [CGFloat] {
        switch pass {
        case .height:
            return [CGFloat(min(1, max(0, height))), marker ? 1 : 0, 1, 1]
        case .color(let dark, let base):
            var t = tone ?? base
            if marker {
                t = dark ? Tone(232, 100, 62) : Tone(212, 80, 44)
            } else if tone != nil && dark {
                let k = t.r > 150 ? 0.66 : 1.02
                t = Tone(t.r * k, t.g * k, t.b * k)
            }
            return [CGFloat(min(255, t.r) / 255), CGFloat(min(255, t.g) / 255), CGFloat(min(255, t.b) / 255), 1]
        }
    }

    private func color(_ height: Double, _ marker: Bool, _ tone: Tone?) -> CGColor {
        CGColor(colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, components: components(height, marker, tone))!
    }

    private var black: CGColor { CGColor(colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, components: [0, 0, 0, 1])! }

    // MARK: Fills

    func fill(_ path: CGPath, _ height: Double, tone: Tone? = nil, marker: Bool = false) {
        context.setFillColor(color(height, marker, tone))
        context.addPath(path)
        context.fillPath()
    }

    func fill(_ svg: String, _ height: Double, tone: Tone? = nil, marker: Bool = false) {
        fill(SVGPath.path(svg), height, tone: tone, marker: marker)
    }

    func disk(_ x: Double, _ y: Double, _ r: Double, _ height: Double, tone: Tone? = nil, marker: Bool = false) {
        fill(Self.circle(x, y, r), height, tone: tone, marker: marker)
    }

    func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, radius: Double = 0, _ height: Double,
             tone: Tone? = nil, marker: Bool = false) {
        fill(Self.rounded(x, y, w, h, radius), height, tone: tone, marker: marker)
    }

    func polygon(_ points: [(Double, Double)], _ height: Double, tone: Tone? = nil, marker: Bool = false) {
        fill(Self.line(points, closed: true), height, tone: tone, marker: marker)
    }

    /// Cuts a hole through the material.
    func hole(_ path: CGPath) {
        context.setFillColor(black)
        context.addPath(path)
        context.fillPath()
    }

    func hole(_ x: Double, _ y: Double, _ r: Double) { hole(Self.circle(x, y, r)) }

    /// A lug or lining: the more of the own limit is used, the flatter it gets; near the limit it turns marker colour.
    func lug(_ points: [(Double, Double)], base: Double, wear: Double, tone: Tone? = nil) {
        polygon(points, base + (1 - base) * (1 - min(wear, 1)) + 0.05, tone: tone, marker: wear > 0.86)
    }

    // MARK: Strokes

    func stroke(_ path: CGPath, width: Double, _ height: Double, tone: Tone? = nil, marker: Bool = false,
                dash: [Double] = [], cap: CGLineCap = .round) {
        context.saveGState()
        context.setStrokeColor(color(height, marker, tone))
        context.setLineWidth(width)
        context.setLineCap(cap)
        if !dash.isEmpty { context.setLineDash(phase: 0, lengths: dash.map { CGFloat($0) }) }
        context.addPath(path)
        context.strokePath()
        context.restoreGState()
    }

    /// Round tube, cable or lace along a path.
    func rope(_ path: CGPath, width: Double, _ height: Double = 1, tone: Tone? = nil, marker: Bool = false,
              low: Double = 0.35) {
        for i in 0..<5 {
            stroke(path, width: width * (1 - Double(i) * 0.19), low + (height - low) * (Double(i + 1) / 5).squareRoot(),
                   tone: tone, marker: marker)
        }
    }

    /// Filled cushion with rounded edges; `edge` is the width of the bevel.
    func puff(_ path: CGPath, _ height: Double, edge: Double, tone: Tone? = nil, low: Double = 0.2, marker: Bool = false) {
        fill(path, height, tone: tone, marker: marker)
        clip(path) {
            for i in stride(from: 9, to: 0, by: -1) {
                stroke(path, width: edge * Double(i) / 4.5, low + (height - low) * (Double(i) / 10).squareRoot(),
                       tone: tone, marker: marker)
            }
        }
    }

    /// Toothed wheel with centre (x, y), root radius `r` and `teeth` teeth of the given depth; `wear` rounds the teeth.
    func cog(_ x: Double, _ y: Double, _ r: Double, teeth: Int, depth: Double, _ height: Double, wear: Double = 0,
             tone: Tone? = nil, marker: Bool = false) {
        var points: [(Double, Double)] = []
        let step = 2 * Double.pi / Double(teeth)
        for i in 0..<teeth {
            for (k, g) in [(0.0, 0.0), (0.3, 0), (0.42 + 0.1 * wear, 1), (0.56 + 0.12 * wear, 1), (0.86, 0)] {
                let radius = r + g * depth * (1 - min(wear, 1) * 0.35), a = step * (Double(i) + k)
                points.append((x + cos(a) * radius, y + sin(a) * radius))
            }
        }
        polygon(points, height, tone: tone, marker: marker)
    }

    // MARK: State

    func clip(_ path: CGPath, _ draw: () -> Void) {
        context.saveGState()
        context.addPath(path)
        context.clip()
        draw()
        context.restoreGState()
    }

    /// Draws translated to (x, y), rotated by `angle` (radians, clockwise on screen) and scaled.
    func at(_ x: Double = 0, _ y: Double = 0, angle: Double = 0, scaleX: Double = 1, scaleY: Double = 1,
            _ draw: () -> Void) {
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.rotate(by: angle)
        context.scaleBy(x: scaleX, y: scaleY)
        draw()
        context.restoreGState()
    }

    // MARK: Paths

    static func circle(_ x: Double, _ y: Double, _ r: Double) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r), transform: nil)
    }

    static func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry), transform: nil)
    }

    static func rounded(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ radius: Double) -> CGPath {
        let r = max(0, min(radius, w / 2, h / 2))
        return CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
    }

    static func line(_ points: [(Double, Double)], closed: Bool = false) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        if closed { path.closeSubpath() }
        return path
    }
}
