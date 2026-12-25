@testable import IKonaData
import IKonaDomain
import Testing

@Suite("MusicPreferencesMapper")
struct MusicPreferencesMapperTests {
    private let mapper = MusicPreferencesMapper()

    @Test("preferences survive a round trip", arguments: MusicAccessory.allCases)
    func roundTrip(accessory: MusicAccessory) {
        let preferences = MusicPreferences(accessory: accessory)
        #expect(mapper.preferences(from: mapper.dictionary(from: preferences)) == preferences)
    }

    @Test("the stored shape uses readable values", arguments: [
        (MusicAccessory.none, "none"), (.shuffle, "shuffle"), (.repeat, "repeat"),
    ])
    func storedShape(accessory: MusicAccessory, value: String) {
        #expect(mapper.dictionary(from: MusicPreferences(accessory: accessory))["accessory"] as? String == value)
    }

    @Test("quick peek survives a round trip", arguments: [
        MusicQuickPeek(isEnabled: false, showsOnTrackChange: true, duration: .seconds(1)),
        MusicQuickPeek(isEnabled: true, showsOnTrackChange: false, duration: .seconds(5)),
    ])
    func quickPeekRoundTrip(quickPeek: MusicQuickPeek) {
        let preferences = MusicPreferences(accessory: .repeat, quickPeek: quickPeek)
        #expect(mapper.preferences(from: mapper.dictionary(from: preferences)) == preferences)
    }

    @Test("a stored peek duration is clamped to the offered range")
    func clampsPeekDuration() {
        #expect(mapper.preferences(from: ["quickPeekDurationSeconds": 0]).quickPeek.duration == .seconds(1))
        #expect(mapper.preferences(from: ["quickPeekDurationSeconds": 60]).quickPeek.duration == .seconds(5))
    }

    @Test("missing quick peek fields keep their defaults")
    func quickPeekFallsBack() {
        let stored = mapper.preferences(from: ["accessory": "repeat", "quickPeekEnabled": false])
        #expect(stored == MusicPreferences(
            accessory: .repeat,
            quickPeek: MusicQuickPeek(isEnabled: false, showsOnTrackChange: true, duration: .seconds(2))
        ))
    }

    @Test("the media key choice survives a round trip and defaults to on", arguments: [false, true])
    func mediaKeysRoundTrip(showsMediaKeys: Bool) {
        let preferences = MusicPreferences(accessory: .shuffle, showsMediaKeys: showsMediaKeys)
        #expect(mapper.preferences(from: mapper.dictionary(from: preferences)) == preferences)
        #expect(mapper.preferences(from: ["accessory": "none"]).showsMediaKeys)
    }

    @Test("media key style survives a round trip", arguments: [MusicMediaKeyStyle.classic, .droplet])
    func mediaKeyStyleRoundTrip(style: MusicMediaKeyStyle) {
        let preferences = MusicPreferences(accessory: .shuffle, mediaKeyStyle: style)
        #expect(mapper.preferences(from: mapper.dictionary(from: preferences)).mediaKeyStyle == style)
        #expect(mapper.dictionary(from: preferences)["mediaKeyStyle"] as? String == style.rawValue)
    }

    @Test("missing or unknown media key style falls back to classic")
    func mediaKeyStyleFallback() {
        #expect(mapper.preferences(from: ["accessory": "repeat"]).mediaKeyStyle == .classic)
        #expect(mapper.preferences(from: ["mediaKeyStyle": "neon"]).mediaKeyStyle == .classic)
        #expect(mapper.preferences(from: ["mediaKeyStyle": 3]).mediaKeyStyle == .classic)
    }

    @Test("following the sound survives a round trip and is off unless stored")
    func followsAudioRoundTrip() {
        let preferences = MusicPreferences(accessory: .shuffle, followsAudio: true)
        #expect(mapper.preferences(from: mapper.dictionary(from: preferences)) == preferences)
        #expect(mapper.dictionary(from: preferences)["waveformFollowsAudio"] as? Bool == true)
        #expect(!mapper.preferences(from: ["accessory": "none"]).followsAudio)
        #expect(!MusicPreferences.default.followsAudio)
    }

    @Test("nothing stored or an unknown value gives the defaults")
    func fallsBack() {
        #expect(mapper.preferences(from: nil) == .default)
        #expect(mapper.preferences(from: ["accessory": "like"]) == .default)
        #expect(mapper.preferences(from: ["accessory": 3]) == .default)
    }
}
