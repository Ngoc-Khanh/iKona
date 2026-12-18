import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("BatteryFormat")
struct BatteryFormatTests {
    private let english = Locale(identifier: "en_US")

    @Test("charging shows the time until full")
    func charging() {
        let status = BatteryStatus(level: 0.5, isOnPowerAdapter: true, isCharging: true, timeRemaining: .seconds(135 * 60))
        #expect(BatteryFormat.detail(status, locale: english) == "2 hr, 15 min until full")
    }

    @Test("on battery shows the time remaining")
    func onBattery() {
        let status = BatteryStatus(level: 0.2, isOnPowerAdapter: false, timeRemaining: .seconds(40 * 60))
        #expect(BatteryFormat.detail(status, locale: english) == "40 min remaining")
    }

    @Test("states without a time")
    func withoutTime() {
        #expect(BatteryFormat.detail(BatteryStatus(level: 0.2, isOnPowerAdapter: false), locale: english) == "Calculating…")
        #expect(BatteryFormat.detail(BatteryStatus(level: 1, isOnPowerAdapter: true, isCharged: true), locale: english) == "Fully charged")
        #expect(BatteryFormat.detail(BatteryStatus(level: 0.8, isOnPowerAdapter: true), locale: english) == "Not charging")
    }

    @Test("percentage is the rounded level")
    func percentage() {
        #expect(BatteryFormat.percentText(BatteryStatus(level: 0.42, isOnPowerAdapter: false)) == "42%")
    }
}
