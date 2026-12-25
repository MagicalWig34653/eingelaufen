import Foundation
import Testing
@testable import Eingelaufen

/// Numbers that the app writes into a text field must read back as the same value (card C17F13FB).
@MainActor @Suite struct NumberInputTests {
    @Test(arguments: [50.0, 300, 1_000, 3_500, 9_000, 12_500.5])
    func prefilledNumberReadsBackUnchanged(value: Double) {
        #expect(ManualActivityView.number(DisplayNames.number(value)) == value)
    }

    private let german = Locale(identifier: "de_DE"), english = Locale(identifier: "en_US")

    @Test(arguments: [("9.000", 9_000.0), ("1.500", 1_500), ("12.500,5", 12_500.5), ("1.000.000", 1_000_000),
                      ("1,5", 1.5), ("1.5", 1.5), ("1.50", 1.5), ("0.500", 0.5), ("9000", 9_000), (" 300 ", 300)])
    func germanInput(text: String, value: Double) {
        #expect(ManualActivityView.number(text, locale: german) == value)
    }

    @Test(arguments: [("9,000", 9_000.0), ("1,500.5", 1_500.5), ("1.5", 1.5), ("1,5", 1.5)])
    func englishInput(text: String, value: Double) {
        #expect(ManualActivityView.number(text, locale: english) == value)
    }

    @Test(arguments: [300.0, 1_000, 9_000, 12_500.5])
    func fieldTextHasNoGrouping(value: Double) {
        for locale in [german, english] {
            let text = DisplayNames.inputNumber(value, locale: locale)
            #expect(text.count == (value == 300 ? 3 : value < 10_000 ? 4 : 7), "\(text)")
            #expect(ManualActivityView.number(text, locale: locale) == value)
        }
    }
}
