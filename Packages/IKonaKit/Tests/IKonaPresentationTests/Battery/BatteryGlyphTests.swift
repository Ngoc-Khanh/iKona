@testable import IKonaPresentation
import SwiftUI
import Testing

@MainActor
@Suite("BatteryGlyph")
struct BatteryGlyphTests {
    @Test("the fill is the level's share of the battery, with a sliver left when nearly empty")
    func fillWidth() {
        #expect(BatteryGlyph.fillWidth(level: 0) == 2)
        #expect(abs(BatteryGlyph.fillWidth(level: 0.1) - 3) < 0.001)
        #expect(abs(BatteryGlyph.fillWidth(level: 0.62) - 18.6) < 0.001)
        #expect(BatteryGlyph.fillWidth(level: 1.4) == 30)
    }
}
