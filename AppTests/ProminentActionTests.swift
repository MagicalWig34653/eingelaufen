import Testing
import UIKit
@testable import Eingelaufen

@MainActor
struct ProminentActionTests {
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func labelIsReadableOnTheTint(style: UIUserInterfaceStyle) throws {
        let traits = UITraitCollection(userInterfaceStyle: style)
        let tint = try #require(UIColor(named: "AccentColor", in: .main, compatibleWith: traits))
        let ratio = contrast(ProminentAction.label.resolvedColor(with: traits), tint.resolvedColor(with: traits))
        #expect(ratio >= 4.5, "contrast \(ratio)")
    }

    private func contrast(_ a: UIColor, _ b: UIColor) -> Double {
        let pair = [luminance(a), luminance(b)].sorted()
        return (pair[1] + 0.05) / (pair[0] + 0.05)
    }

    private func luminance(_ color: UIColor) -> Double {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        let linear = [r, g, b].map { Double($0) <= 0.04045 ? Double($0) / 12.92 : pow((Double($0) + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}
