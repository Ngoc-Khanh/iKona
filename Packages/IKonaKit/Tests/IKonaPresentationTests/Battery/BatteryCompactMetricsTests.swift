@testable import IKonaPresentation
import Testing

@MainActor
@Suite("BatteryCompactMetrics")
struct BatteryCompactMetricsTests {
    @Test("leading room fits each label and keeps the Display HUD's gap to the notch")
    func leadingRoom() {
        #expect(BatteryCompactMetrics.leadingRoom(for: .charging, hidesLabel: false) == 57)
        #expect(BatteryCompactMetrics.leadingRoom(for: .lowBattery, hidesLabel: false) == 73)
        #expect(BatteryCompactMetrics.leadingRoom(for: .lowPowerMode, hidesLabel: false) == 102)
        #expect(BatteryCompactMetrics.leadingRoom(for: .lowPowerMode, hidesLabel: true) == 0)
    }

    @Test("trailing room fits the glyph, and the percentage when shown")
    func trailingRoom() {
        #expect(BatteryCompactMetrics.trailingRoom(hidesPercentage: true) == 12.5)
        #expect(BatteryCompactMetrics.trailingRoom(hidesPercentage: false) == 54.5)
    }
}
