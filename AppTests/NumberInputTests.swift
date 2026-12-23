import Foundation
import Testing
@testable import Eingelaufen

/// Numbers that the app writes into a text field must read back as the same value (card C17F13FB).
@MainActor @Suite struct NumberInputTests {
    @Test(arguments: [50.0, 300, 1_000, 3_500, 9_000, 12_500.5])
    func prefilledNumberReadsBackUnchanged(value: Double) {
        #expect(ManualActivityView.number(DisplayNames.number(value)) == value)
    }
}
