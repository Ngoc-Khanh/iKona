import IKonaDomain
import Testing

@Suite("BatteryPreferences")
struct BatteryPreferencesTests {
    @Test("defaults match the spec")
    func defaults() {
        let value = BatteryPreferences.default
        #expect(value.isEnabled)
        #expect(value.displayDuration == .seconds(2))
        #expect(value.warnsOnLowBattery)
        #expect(value.lowBatteryThreshold == 20)
        #expect(value.playsSoundOnLowBattery)
        #expect(value.notifiesOnLowPowerMode)
        #expect(!value.hidesLabel)
        #expect(!value.hidesPercentage)
    }

    @Test("duration and threshold are clamped to their ranges")
    func clamping() {
        let low = BatteryPreferences(
            isEnabled: true, displayDuration: .milliseconds(100), warnsOnLowBattery: true,
            lowBatteryThreshold: 1, playsSoundOnLowBattery: true, notifiesOnLowPowerMode: true,
            hidesLabel: false, hidesPercentage: false
        )
        #expect(low.displayDuration == .milliseconds(500))
        #expect(low.lowBatteryThreshold == 5)
        let high = BatteryPreferences(
            isEnabled: true, displayDuration: .seconds(9), warnsOnLowBattery: true,
            lowBatteryThreshold: 80, playsSoundOnLowBattery: true, notifiesOnLowPowerMode: true,
            hidesLabel: false, hidesPercentage: false
        )
        #expect(high.displayDuration == .seconds(5))
        #expect(high.lowBatteryThreshold == 50)
    }

    @Test("status clamps its level and rounds the percentage")
    func statusLevel() {
        #expect(BatteryStatus(level: 1.4, isOnPowerAdapter: false).level == 1)
        #expect(BatteryStatus(level: -0.2, isOnPowerAdapter: false).level == 0)
        #expect(BatteryStatus(level: 0.205, isOnPowerAdapter: false).percentage == 21)
        #expect(BatteryStatus(level: .nan, isOnPowerAdapter: false).level == 0)
        #expect(BatteryStatus(level: .nan, isOnPowerAdapter: false).percentage == 0)

        var mutated = BatteryStatus(level: 0.5, isOnPowerAdapter: false)
        mutated.level = 3
        #expect(mutated.percentage == 100)
        mutated.level = .infinity
        #expect(mutated.percentage == 0)
    }
}
