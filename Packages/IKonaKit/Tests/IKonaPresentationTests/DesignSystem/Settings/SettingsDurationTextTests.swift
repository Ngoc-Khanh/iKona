import Foundation
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Settings duration text")
struct SettingsDurationTextTests {
    @Test("every duration reads with one decimal", arguments: [(0.5, "0.5"), (3, "3.0"), (1.2000000000000002, "1.2")])
    func oneDecimal(seconds: Double, text: String) {
        #expect(SettingsDurationText.number(seconds, locale: Locale(identifier: "en")) == text)
    }

    @Test("the decimal separator follows the language")
    func separator() {
        #expect(SettingsDurationText.number(1.5, locale: Locale(identifier: "vi")) == "1,5")
    }
}
