import CoreGraphics
import Foundation

/// Lights a height map per pixel (rubber relief). Shared by the part pictures and the picture catalogue.
enum ReliefLight {
    struct Settings {
        /// Reference length in pixels for blur radius and bump strength.
        var size: Double
        var dark: Bool
        /// Foam surfaces are matter and get deeper shadows in grooves.
        var foam = false
    }

    /// - Parameters:
    ///   - height: relief height 0...1 per pixel.
    ///   - marker: share of the wear marker per pixel (no grain there).
    ///   - alpha: share of material per pixel.
    ///   - base: unlit RGB colour, three values per pixel.
    static func image(width W: Int, height H: Int, height heightMap: [Float], marker: [Float], alpha: [Float],
                      base: [Float], settings: Settings) -> CGImage? {
        let count = W * H, u = settings.size
        let r = max(1, Int((u * 0.0052).rounded()))
        let height = blur(blur(heightMap, W, H, r), W, H, r)
        let wide = blur(blur(height, W, H, r * 5), W, H, r * 5)
        let shadow = blur(blur(alpha, W, H, r * 4), W, H, r * 4)
        let K = Float(u * 0.032)
        let lx: Float = -0.5, ly: Float = -0.62
        let lz = max(0.2, 1 - lx * lx - ly * ly).squareRoot()
        let gloss: Float = settings.foam ? 0.22 : 0.34
        let offset = r * 5
        var out = [UInt8](repeating: 0, count: count * 4)
        var seed: UInt32 = 0x2545_F491
        for y in 0..<H {
            for x in 0..<W {
                let j = y * W + x
                seed = seed &* 1_664_525 &+ 1_013_904_223
                let grain: Float = marker[j] > 0.4 ? 0 : (Float(seed >> 16) / 65_535 - 0.5) * 0.09
                let nx = -(height[y * W + min(W - 1, x + 1)] - height[y * W + max(0, x - 1)]) * K + grain
                let ny = -(height[min(H - 1, y + 1) * W + x] - height[max(0, y - 1) * W + x]) * K + grain
                let n = 1 / (nx * nx + ny * ny + 1).squareRoot()
                let f = (nx * lx + ny * ly + lz) * n - lz
                let A = alpha[j]
                var a: Float = 0
                if A < 0.99 {
                    let sy = y - offset, sx = x - (offset >> 1)
                    let s = sy >= 0 && sx >= 0 ? shadow[sy * W + sx] : 0
                    a = s * (settings.dark ? 150 : 88) * (1 - A)
                }
                if A > 0.01 {
                    let g = powf(max(0, f), 1.6) * (base[j * 3] > 150 ? 0.8 : gloss * 2.6)
                    let ao = max(0, wide[j] - height[j])
                    let e = (1 + f * (f < 0 ? 0.95 : 0.55)) * (1 - ao * (settings.foam ? 0.62 : 0.7))
                    for z in 0..<3 {
                        out[j * 4 + z] = UInt8(min(255, max(0, base[j * 3 + z] * e + g * 150)))
                    }
                    a = max(a, A * 255)
                }
                out[j * 4 + 3] = UInt8(min(255, max(0, a)))
            }
        }
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let provider = CGDataProvider(data: Data(out) as CFData) else { return nil }
        return CGImage(width: W, height: H, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: W * 4, space: space,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue), provider: provider,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    private static func blur(_ a: [Float], _ W: Int, _ H: Int, _ r: Int) -> [Float] {
        if r < 1 { return a }
        var b = [Float](repeating: 0, count: a.count)
        var c = b
        let n = Float(2 * r + 1)
        for y in 0..<H {
            let o = y * W
            var s: Float = 0
            for i in -r...r { s += a[o + max(0, min(W - 1, i))] }
            for i in 0..<W {
                b[o + i] = s / n
                s += a[o + min(W - 1, i + r + 1)] - a[o + max(0, i - r)]
            }
        }
        for i in 0..<W {
            var s: Float = 0
            for y in -r...r { s += b[max(0, min(H - 1, y)) * W + i] }
            for y in 0..<H {
                c[y * W + i] = s / n
                s += b[min(H - 1, y + r + 1) * W + i] - b[max(0, y - r) * W + i]
            }
        }
        return c
    }
}
