import Foundation
import IKonaDomain

extension NowPlaying {
    /// The same session re-anchored at `date`, as the player will report it after a command.
    func updated(isPlaying: Bool, elapsed: Duration, at date: Date) -> NowPlaying {
        NowPlaying(
            track: track,
            isPlaying: isPlaying,
            elapsed: elapsed,
            measuredAt: date,
            playbackRate: isPlaying ? max(playbackRate, 1) : 0,
            sourceBundleID: sourceBundleID,
            artwork: artwork,
            shuffleMode: shuffleMode,
            repeatMode: repeatMode,
            supportsRepeatOne: supportsRepeatOne
        )
    }

    /// The same session with other modes, as the player will report it after a mode command.
    func updated(shuffleMode: ShuffleMode? = nil, repeatMode: RepeatMode? = nil) -> NowPlaying {
        NowPlaying(
            track: track,
            isPlaying: isPlaying,
            elapsed: elapsed,
            measuredAt: measuredAt,
            playbackRate: playbackRate,
            sourceBundleID: sourceBundleID,
            artwork: artwork,
            shuffleMode: shuffleMode ?? self.shuffleMode,
            repeatMode: repeatMode ?? self.repeatMode,
            supportsRepeatOne: supportsRepeatOne
        )
    }
}
