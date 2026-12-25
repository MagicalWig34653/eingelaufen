import CoreText
import SwiftUI
import UIKit

/// Design tokens of the app: warm paper, teal accent, running-track red. Light and dark follow the system.
enum Theme {
    static let background = dynamic(0xF1EDE5, 0x17110D)
    static let panel = dynamic(0xFFFDF9, 0x241C17)
    static let text = dynamic(0x241A14, 0xFBF3E8)
    static let muted = dynamic(0x6A5D52, 0xB9AA9C)
    static let accent = dynamic(0x0F6B61, 0x4FD0BF)
    static let errorText = dynamic(0xB63A18, 0xFF9672)
    static let red = dynamic(0xD4502C, 0xEE6A42)
    static let track = dynamic(0xDDD5C8, 0x3C312A)
    static let trackFill = dynamic(0x9E958B, 0x7D736B)
    static let trackLine = dynamic(0xFFFDF9, 0x17110D)

    static let cardRadius: CGFloat = 22

    static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// Headline face "Anybody" (SIL OFL, `Anybody-OFL.txt` in the bundle), wide and heavy. Body text stays in SF.
enum DisplayFont {
    static let postScriptName = "Anybody-Thin" // default instance of the variable font; axes set below
    private static let widthAxis = 0x7764_7468 // 'wdth'
    private static let weightAxis = 0x7767_6874 // 'wght'

    static func uiFont(size: CGFloat, weight: CGFloat = 750, width: CGFloat = 118) -> UIFont {
        let variation = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        let descriptor = UIFontDescriptor(fontAttributes: [
            .name: postScriptName,
            variation: [widthAxis: width, weightAxis: weight],
        ])
        return UIFont(descriptor: descriptor, size: size)
    }

    /// Scales with Dynamic Type like the given text style; `category` is the current `dynamicTypeSize`.
    static func font(size: CGFloat, relativeTo style: UIFont.TextStyle, category: DynamicTypeSize,
                     maximum: CGFloat? = nil) -> Font {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(category))
        var scaled = UIFontMetrics(forTextStyle: style).scaledValue(for: size, compatibleWith: traits)
        if let maximum { scaled = min(scaled, maximum) }
        return Font(uiFont(size: scaled))
    }
}

private struct DisplayFontModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize
    let size: CGFloat
    let style: UIFont.TextStyle
    let maximum: CGFloat?

    func body(content: Content) -> some View {
        content.font(DisplayFont.font(size: size, relativeTo: style, category: typeSize, maximum: maximum))
    }
}

extension View {
    func displayFont(_ size: CGFloat, relativeTo style: UIFont.TextStyle, maximum: CGFloat? = nil) -> some View {
        modifier(DisplayFontModifier(size: size, style: style, maximum: maximum))
    }
}
