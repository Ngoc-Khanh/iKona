import Foundation
import IKonaDomain
import Testing

@Suite("Shuffle and repeat modes")
struct PlaybackModeTests {
    @Test("toggling shuffle flips it")
    func shuffleToggles() {
        #expect(ShuffleMode.off.toggled == .on)
        #expect(ShuffleMode.on.toggled == .off)
    }

    @Test("repeat cycles off, all, one, then off again")
    func repeatCycles() {
        #expect(RepeatMode.off.next == .all)
        #expect(RepeatMode.all.next == .one)
        #expect(RepeatMode.one.next == .off)
    }

    @Test("repeat skips one for a player that cannot repeat a single track")
    func repeatCyclesWithoutOne() {
        #expect(RepeatMode.off.next(includingOne: false) == .all)
        #expect(RepeatMode.all.next(includingOne: false) == .off)
        #expect(RepeatMode.one.next(includingOne: false) == .off)
        #expect(RepeatMode.all.next(includingOne: true) == .one)
    }

    @Test("a session without reported modes has none")
    func modesDefaultToUnknown() {
        let nowPlaying = NowPlaying(
            track: Track(title: "Song", artist: nil, album: nil, duration: nil),
            isPlaying: true,
            elapsed: .zero,
            measuredAt: Date(timeIntervalSinceReferenceDate: 0),
            playbackRate: 1,
            sourceBundleID: nil,
            artwork: nil
        )
        #expect(nowPlaying.shuffleMode == nil)
        #expect(nowPlaying.repeatMode == nil)
        #expect(nowPlaying.supportsRepeatOne)
    }

    @Test("music preferences default to the shuffle accessory")
    func defaultAccessory() {
        #expect(MusicPreferences.default == MusicPreferences(accessory: .shuffle))
        #expect(MusicAccessory.allCases == [.none, .shuffle, .repeat])
    }

    @Test("quick peek is on by default, also for new tracks, for two seconds")
    func defaultQuickPeek() {
        #expect(MusicPreferences.default.quickPeek == MusicQuickPeek.default)
        #expect(MusicQuickPeek.default == MusicQuickPeek(isEnabled: true, showsOnTrackChange: true, duration: .seconds(2)))
        #expect(MusicQuickPeek.durationRange == .seconds(1) ... .seconds(5))
    }

    @Test("media keys show on the compact island by default")
    func defaultShowsMediaKeys() {
        #expect(MusicPreferences.default.showsMediaKeys)
    }

    @Test("media key style defaults to classic")
    func defaultMediaKeyStyle() {
        #expect(MusicPreferences.default.mediaKeyStyle == .classic)
        #expect(MusicMediaKeyStyle.allCases == [.classic, .droplet])
    }
}
