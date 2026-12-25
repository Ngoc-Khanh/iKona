import IKonaApplication
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("BatteryCardView")
struct BatteryCardViewTests {
    private func notice(_ id: String, level: Double) -> BatteryNotificationSnapshot {
        BatteryNotificationSnapshot(activityID: id, generation: 1, kind: .charging,
                                    status: BatteryStatus(level: level, isOnPowerAdapter: true, isCharging: true))
    }

    @Test("a card follows its own notice and keeps the last one while the next notice takes over")
    func followsOwnNotice() {
        let first = notice("battery.1", level: 0.5)
        let update = notice("battery.1", level: 0.6)
        let next = notice("battery.2", level: 0.1)

        #expect(BatteryCardView.snapshot(for: "battery.1", latest: first, held: nil) == first)
        #expect(BatteryCardView.snapshot(for: "battery.1", latest: update, held: first) == update)
        #expect(BatteryCardView.snapshot(for: "battery.1", latest: next, held: update) == update)
        #expect(BatteryCardView.snapshot(for: "battery.1", latest: nil, held: update) == update)
    }

    @Test("a card never draws another activity's notice")
    func neverDrawsAnotherNotice() {
        let first = notice("battery.1", level: 0.5)
        let next = notice("battery.2", level: 0.1)

        #expect(BatteryCardView.snapshot(for: "battery.2", latest: nil, held: first) == nil)
        #expect(BatteryCardView.snapshot(for: "battery.1", latest: next, held: nil) == nil)
    }
}
