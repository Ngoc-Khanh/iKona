@testable import IKonaData
import IKonaDomain
import Testing

@Suite("LockScreenPreferencesMapper")
struct LockScreenPreferencesMapperTests {
    private let mapper = LockScreenPreferencesMapper()

    @Test("preferences survive a round trip", arguments: [true, false])
    func roundTrip(isEnabled: Bool) {
        let value = LockScreenPreferences(isEnabled: isEnabled)
        #expect(mapper.preferences(from: mapper.dictionary(from: value)) == value)
    }

    @Test("missing and invalid values fall back to defaults")
    func fallback() {
        #expect(mapper.preferences(from: nil) == .default)
        #expect(mapper.preferences(from: ["isEnabled": "yes"]) == .default)
    }
}
