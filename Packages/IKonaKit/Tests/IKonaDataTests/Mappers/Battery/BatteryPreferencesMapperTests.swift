@testable import IKonaData
import IKonaDomain
import Testing

@Suite("BatteryPreferencesMapper")
struct BatteryPreferencesMapperTests {
    private let mapper = BatteryPreferencesMapper()

    @Test("preferences survive a round trip")
    func roundTrip() {
        let value = BatteryPreferences(
            isEnabled: false, displayDuration: .milliseconds(3_500), warnsOnLowBattery: false,
            lowBatteryThreshold: 35, playsSoundOnLowBattery: false, notifiesOnLowPowerMode: false,
            hidesLabel: true, hidesPercentage: true
        )
        #expect(mapper.preferences(from: mapper.dictionary(from: value)) == value)
    }

    @Test("missing, invalid and out-of-range values fall back or clamp")
    func fallback() {
        #expect(mapper.preferences(from: nil) == .default)
        let result = mapper.preferences(from: [
            "displayDuration": 80.0,
            "lowBatteryThreshold": 90,
            "warnsOnLowBattery": "yes",
        ])
        #expect(result.displayDuration == BatteryPreferences.durationRange.upperBound)
        #expect(result.lowBatteryThreshold == 50)
        #expect(result.warnsOnLowBattery == BatteryPreferences.default.warnsOnLowBattery)
    }

    @Test("non-finite stored durations fall back to the default")
    func nonFiniteDurationFallsBack() {
        for seconds in [Double.nan, .infinity, -.infinity] {
            let result = mapper.preferences(from: ["displayDuration": seconds])
            #expect(result.displayDuration == BatteryPreferences.default.displayDuration)
        }
    }

    @Test("huge stored duration clamps to the maximum")
    func hugeDurationClamps() {
        let result = mapper.preferences(from: ["displayDuration": 1e300])
        #expect(result.displayDuration == BatteryPreferences.durationRange.upperBound)
    }
}
