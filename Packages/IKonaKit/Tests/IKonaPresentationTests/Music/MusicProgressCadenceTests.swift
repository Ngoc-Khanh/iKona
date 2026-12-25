import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@Suite("MusicProgressCadence")
struct MusicProgressCadenceTests {
    private func nowPlaying(duration: Duration?, isPlaying: Bool = true, playbackRate: Double = 1) -> NowPlaying {
        NowPlaying(
            track: Track(title: "Song", artist: "Artist", album: nil, duration: duration),
            isPlaying: isPlaying,
            elapsed: .zero,
            measuredAt: Date(timeIntervalSinceReferenceDate: 1_000),
            playbackRate: playbackRate,
            sourceBundleID: nil,
            artwork: nil
        )
    }

    private func interval(_ nowPlaying: NowPlaying?, pixels: Double = 760) -> Duration? {
        MusicProgressCadence.interval(for: nowPlaying, pixels: pixels)
    }

    @Test("Redraws about once per pixel the bar moves, a whole number of times a second", arguments: [
        (Duration.seconds(190), 4), (.seconds(152), 5), (.seconds(140), 6),
    ])
    func followsTheBar(duration: Duration, rate: Int) {
        #expect(interval(nowPlaying(duration: duration)) == .seconds(1) / rate)
    }

    @Test("Faster playback redraws more often")
    func playbackRate() {
        #expect(interval(nowPlaying(duration: .seconds(190), playbackRate: 2)) == .seconds(1) / 8)
    }

    @Test("A short clip keeps the smoothest rate")
    func shortClip() {
        #expect(interval(nowPlaying(duration: .seconds(10))) == .seconds(1) / 15)
    }

    @Test("The times stay current when the bar barely moves", arguments: [Duration.seconds(7_200), .zero, nil])
    func slowBar(duration: Duration?) {
        #expect(interval(nowPlaying(duration: duration)) == .seconds(1) / 4)
    }

    @Test("A bar that has no width yet uses the slowest rate")
    func noWidth() {
        #expect(interval(nowPlaying(duration: .seconds(10)), pixels: 0) == .seconds(1) / 4)
    }

    @Test("A playback rate that is not a number uses the slowest rate")
    func invalidPlaybackRate() {
        #expect(interval(nowPlaying(duration: .seconds(190), playbackRate: .nan)) == .seconds(1) / 4)
    }

    @Test("Nothing redraws while paused or with nothing playing")
    func still() {
        #expect(interval(nowPlaying(duration: .seconds(190), isPlaying: false)) == nil)
        #expect(interval(nil) == nil)
    }
}
