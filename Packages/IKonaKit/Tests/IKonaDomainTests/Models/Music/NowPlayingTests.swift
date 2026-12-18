import Foundation
import IKonaDomain
import Testing

@Suite("NowPlaying")
struct NowPlayingTests {
    private let measuredAt = Date(timeIntervalSinceReferenceDate: 1_000)

    private func nowPlaying(
        isPlaying: Bool = true,
        duration: Duration? = .seconds(200),
        elapsed: Duration = .seconds(50),
        rate: Double = 1
    ) -> NowPlaying {
        NowPlaying(
            track: Track(title: "Song", artist: "Artist", album: "Album", duration: duration),
            isPlaying: isPlaying,
            elapsed: elapsed,
            measuredAt: measuredAt,
            playbackRate: rate,
            sourceBundleID: "com.example.player",
            artwork: nil
        )
    }

    @Test("elapsed time advances with the playback rate while playing")
    func advancesWhilePlaying() {
        #expect(nowPlaying().elapsed(at: measuredAt.addingTimeInterval(10)) == .seconds(60))
        #expect(nowPlaying(rate: 2).elapsed(at: measuredAt.addingTimeInterval(10)) == .seconds(70))
    }

    @Test("elapsed time is frozen while paused")
    func frozenWhilePaused() {
        #expect(nowPlaying(isPlaying: false).elapsed(at: measuredAt.addingTimeInterval(30)) == .seconds(50))
    }

    @Test("elapsed time stays within zero and the track duration")
    func clamped() {
        #expect(nowPlaying().elapsed(at: measuredAt.addingTimeInterval(500)) == .seconds(200))
        #expect(nowPlaying().elapsed(at: measuredAt.addingTimeInterval(-100)) == .zero)
    }

    @Test("progress is the elapsed fraction, or nil without a duration")
    func progress() {
        #expect(nowPlaying().progress(at: measuredAt) == 0.25)
        #expect(nowPlaying(duration: nil).progress(at: measuredAt) == nil)
        #expect(nowPlaying(duration: .zero).progress(at: measuredAt) == nil)
    }
}
