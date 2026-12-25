import IKonaDomain
import SwiftUI
import Testing
@testable import IKonaPresentation

@Suite("Battery notice style")
@MainActor
struct BatteryNoticeStyleTests {
    @Test("Low Power Mode is a solid amber capsule with a black battery")
    func lowPowerMode() {
        let amber = Color(red: 0xFB / 255.0, green: 0xBD / 255.0, blue: 0x3A / 255.0)
        let kind = BatteryNoticeKind.lowPowerMode
        #expect(kind.capsule == amber)
        #expect(kind.fill == amber)
        #expect(kind.subtitleColor == amber)
        #expect(kind.shell == Color(red: 0, green: 0, blue: 0))
    }
}
