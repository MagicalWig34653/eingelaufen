import CoreGraphics

struct PictureRequest: Hashable, Sendable {
    var id: String
    var view: PictureViewKind = .side
    /// Index into the picture's colourways, wrapped.
    var colorway = 0
    var wear: Double = 0
    var width: Int
    var height: Int
    var dark = false
}

enum PictureRenderer {
    static func image(_ request: PictureRequest, of picture: Picture) -> CGImage? {
        guard let drawing = picture.drawing(request.view),
              request.width > 8, request.height > 8 else { return nil }
        let W = request.width, H = request.height
        let style = PictureStyle(tone: picture.colorways[request.colorway % picture.colorways.count],
                                 wear: min(1.1, max(0, request.wear)), dark: request.dark)
        let base = request.dark ? drawing.material.dark : drawing.material.light
        guard let map = bitmap(drawing, style, .height, W, H),
              let colors = bitmap(drawing, style, .color(dark: request.dark, base: base), W, H) else { return nil }
        let count = W * H
        var height = [Float](repeating: 0, count: count), marker = height, alpha = height
        var color = [Float](repeating: 0, count: count * 3)
        let fallback = [Float(base.r), Float(base.g), Float(base.b)]
        for i in 0..<count {
            height[i] = Float(map[i * 4]) / 255
            marker[i] = Float(map[i * 4 + 1]) / 255
            alpha[i] = Float(map[i * 4 + 2]) / 255
            let a = Float(colors[i * 4 + 3])
            for z in 0..<3 { color[i * 3 + z] = a > 0 ? Float(colors[i * 4 + z]) * 255 / a : fallback[z] }
        }
        return ReliefLight.image(width: W, height: H, height: height, marker: marker, alpha: alpha, base: color,
                                 settings: .init(size: Double(min(W, H)) * drawing.relief, dark: request.dark,
                                                 foam: request.view == .sole))
    }

    private static func bitmap(_ drawing: PictureDrawing, _ style: PictureStyle, _ pass: PictureCanvas.Pass,
                               _ W: Int, _ H: Int) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: W * H * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: W, height: H, bitsPerComponent: 8,
                                          bytesPerRow: W * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            if case .height = pass {
                context.setFillColor(CGColor(colorSpace: space, components: [0, 0, 0, 1])!)
                context.fill(CGRect(x: 0, y: 0, width: W, height: H))
            }
            context.translateBy(x: 0, y: CGFloat(H))
            context.scaleBy(x: 1, y: -1)
            let scale = min(Double(W) / drawing.width, Double(H) / drawing.height) * 0.95
            context.translateBy(x: Double(W) / 2, y: Double(H) / 2)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -drawing.width / 2, y: -drawing.height / 2)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            drawing.draw(PictureCanvas(context: context, pass: pass), style)
            return true
        }
        return drawn ? pixels : nil
    }
}
