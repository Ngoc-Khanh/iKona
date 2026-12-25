@testable import IKonaData
import IKonaDomain
import Testing

@Suite("LockScreenPreferencesMapper")
struct LockScreenPreferencesMapperTests {
    private let mapper = LockScreenPreferencesMapper()

    @Test("preferences survive a round trip", arguments: [true, false], [true, false])
    func roundTrip(isEnabled: Bool, playsSounds: Bool) {
        let value = LockScreenPreferences(isEnabled: isEnabled, playsSounds: playsSounds)
        #expect(mapper.preferences(from: mapper.dictionary(from: value)) == value)
    }

    @Test("missing and invalid values fall back to defaults")
    func fallback() {
        #expect(mapper.preferences(from: nil) == .default)
        #expect(mapper.preferences(from: ["isEnabled": "yes", "playsSounds": 3.5]) == .default)
    }

    @Test("preferences saved before sounds existed keep their choice and turn sounds on")
    func olderPreferences() {
        #expect(mapper.preferences(from: ["isEnabled": false]) == LockScreenPreferences(isEnabled: false, playsSounds: true))
    }
}
