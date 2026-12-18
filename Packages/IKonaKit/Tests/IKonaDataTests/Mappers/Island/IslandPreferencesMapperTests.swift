@testable import IKonaData
import IKonaDomain
import Testing

@Suite("IslandPreferencesMapper")
struct IslandPreferencesMapperTests {
    private let mapper = IslandPreferencesMapper()

    @Test("preferences survive a round trip")
    func roundTrip() {
        let preferences = IslandPreferences(
            display: .mainDisplay, expandsOnHover: false, hoverDelay: .milliseconds(700), playsHapticFeedback: false
        )
        #expect(mapper.preferences(from: mapper.dictionary(from: preferences)) == preferences)
    }

    @Test("the stored shape uses readable keys and milliseconds")
    func storedShape() {
        let dictionary = mapper.dictionary(from: .default)
        #expect(dictionary["display"] as? String == "automatic")
        #expect(dictionary["expandsOnHover"] as? Bool == true)
        #expect(dictionary["hoverDelayMilliseconds"] as? Int == 300)
        #expect(dictionary["playsHapticFeedback"] as? Bool == true)
    }

    @Test("a large hover delay encodes as the maximum milliseconds")
    func encodesClampedDelay() {
        var preferences = IslandPreferences.default
        preferences.hoverDelay = .seconds(1_000_000_000)
        #expect(mapper.dictionary(from: preferences)["hoverDelayMilliseconds"] as? Int == 1_000)
    }

    @Test("only a previously enabled Liquid Glass setting migrates to Clear")
    func migratesLegacyAppearance() {
        let enabled = mapper.preferences(from: ["usesLiquidGlass": true])
        #expect(mapper.dictionary(from: enabled)["appearance"] as? String == "clear")
        #expect(mapper.dictionary(from: enabled)["usesLiquidGlass"] == nil)
        #expect(mapper.preferences(from: ["usesLiquidGlass": false]) == .default)
        #expect(mapper.preferences(from: ["usesLiquidGlass": "invalid"]) == .default)
    }

    @Test("a saved appearance wins over the legacy flag", arguments: ["default", "clear", "glass"])
    func roundTripsAppearance(_ appearance: String) {
        let preferences = mapper.preferences(from: ["appearance": appearance, "usesLiquidGlass": true])
        #expect(mapper.dictionary(from: preferences)["appearance"] as? String == appearance)
    }

    @Test("an unrecognized appearance falls back without reviving an old choice")
    func corruptAppearance() {
        let preferences = mapper.preferences(from: ["appearance": "unknown", "usesLiquidGlass": true])
        #expect(preferences == .default)
    }

    @Test("nothing stored gives the defaults")
    func missing() {
        #expect(mapper.preferences(from: nil) == .default)
        #expect(mapper.preferences(from: [:]) == .default)
    }

    @Test("unreadable values fall back per field and the delay is clamped")
    func corrupt() {
        let preferences = mapper.preferences(from: [
            "display": "moon",
            "expandsOnHover": false,
            "hoverDelayMilliseconds": 5_000,
            "playsHapticFeedback": "often",
        ])
        #expect(preferences == IslandPreferences(display: .automatic, expandsOnHover: false, hoverDelay: .seconds(1), playsHapticFeedback: true))
        #expect(mapper.preferences(from: ["hoverDelayMilliseconds": 0]).hoverDelay == .milliseconds(100))
    }
}
