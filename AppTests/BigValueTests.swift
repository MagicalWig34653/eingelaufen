import Testing
@testable import Eingelaufen

/// The wide display face hyphenated "(unvollständig)" inside a half-width total (card C5DDFD99):
/// a trailing qualifier is set apart so it can be drawn in the small face.
@MainActor @Suite struct BigValueTests {
    @Test(arguments: [("49,8 km (unvollständig)", "49,8 km", "(unvollständig)"),
                      ("4 h 30 min (Schätzung)", "4 h 30 min", "(Schätzung)")])
    func qualifierIsSetApart(text: String, value: String, qualifier: String) {
        #expect(BigValue.split(text) == BigValue.Parts(value: value, qualifier: qualifier))
    }

    @Test(arguments: ["655 km", "Keine Daten"])
    func plainValueStaysWhole(text: String) {
        #expect(BigValue.split(text) == BigValue.Parts(value: text, qualifier: nil))
    }
}
