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
    }

    // macOS keeps reporting "not charging" for up to a minute after the charger goes in, which is exactly when
    // the card is up.
    @Test("a charger that has not started charging reads as connected")
    func justPluggedIn() {
        let status = BatteryStatus(level: 0.16, isOnPowerAdapter: true)
        #expect(BatteryFormat.detail(status, locale: english) == "Power connected")
        #expect(BatteryFormat.subtitle(.charging, status, locale: english) == "Power connected")
        #expect(BatteryFormat.spokenValue(.charging, status, locale: english) == "Power connected")
    }

    @Test("the card's title and spoken sentence name the notice")
    func cardText() {
        let status = BatteryStatus(level: 0.1, isOnPowerAdapter: false)
        #expect(BatteryFormat.title(.lowBattery, status) == "10% Battery")
        #expect(BatteryFormat.title(.charging, status) == "10% Battery")
        #expect(BatteryFormat.subtitle(.lowBattery, status, locale: english) == "Click to open Battery settings")
        #expect(BatteryFormat.subtitle(.lowPowerMode, status, locale: english) == "Low Power Mode enabled")
        #expect(BatteryFormat.spoken(.lowBattery, status) == "Low battery, 10 percent")
    }

    @Test("VoiceOver adds the charging card's line as its value")
    func spokenValue() {
        let status = BatteryStatus(level: 0.5, isOnPowerAdapter: true, isCharging: true, timeRemaining: .seconds(135 * 60))
        #expect(BatteryFormat.spokenValue(.charging, status, locale: english) == "2 hr, 15 min until full")
        #expect(BatteryFormat.spokenValue(.lowBattery, status, locale: english) == "")
        #expect(BatteryFormat.spokenValue(.lowPowerMode, status, locale: english) == "")
    }

    @Test("the compact notice shows the short time to full")
    func compactTime() {
        let status = BatteryStatus(level: 0.26, isOnPowerAdapter: true, isCharging: true,
                                   timeRemaining: .seconds(159 * 60))
        #expect(BatteryFormat.compactTimeToFull(status, locale: english) == "2h 39m")
        #expect(BatteryFormat.compactTimeToFull(BatteryStatus(level: 0.2, isOnPowerAdapter: false), locale: english) == "")
        #expect(BatteryFormat.spoken(.timeToFull, status) == "Charging, 26 percent")
        #expect(BatteryFormat.spokenValue(.timeToFull, status, locale: english) == "2 hr, 39 min until full")
    }
}
