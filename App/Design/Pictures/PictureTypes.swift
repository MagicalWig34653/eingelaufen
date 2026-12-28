import CoreGraphics

enum PictureGroup: String, CaseIterable, Sendable {
    case runningShoes, carbonShoes, otherShoes, bikes, wheels, bottomBrackets, drivetrain, brakes, tires, accessories
}

enum PictureViewKind: String, Sendable {
    case side, sole
}

struct PictureStyle: Sendable {
    /// Main colour of the colourway.
    var tone: Tone
    /// Share of the user's own limit, 0...1.1; 0 = new or no limit. Never a real wear value.
    var wear: Double
    var dark: Bool
}

/// Base material of everything drawn without a tone, light and dark.
struct PictureMaterial: Sendable {
    var light: Tone, dark: Tone
    static let foam = PictureMaterial(light: Tone(243, 241, 237), dark: Tone(104, 99, 94))
    static let rubber = PictureMaterial(light: Tone(58, 61, 63), dark: Tone(45, 48, 50))
    static let metal = PictureMaterial(light: Tone(190, 195, 198), dark: Tone(122, 128, 131))
    static let lining = PictureMaterial(light: Tone(92, 95, 97), dark: Tone(70, 74, 76))
}

/// One drawing of a picture: a design box of `width` x `height`, scaled into the requested image.
struct PictureDrawing: Sendable {
    var width: Double, height: Double
    /// Finer relief for small detail when below 1 (factor on the image size).
    var relief: Double = 1
    var material: PictureMaterial = .metal
    var draw: @Sendable (PictureCanvas, PictureStyle) -> Void
}

/// A shape of the catalogue. `id` is stable and stored by later picture selection; never rename one.
struct Picture: Sendable {
    var id: String
    var group: PictureGroup
    var colorways: [Tone]
    var side: PictureDrawing
    var sole: PictureDrawing? = nil

    var views: [PictureViewKind] { sole == nil ? [.side] : [.side, .sole] }

    func drawing(_ view: PictureViewKind) -> PictureDrawing? { view == .side ? side : sole }
}
