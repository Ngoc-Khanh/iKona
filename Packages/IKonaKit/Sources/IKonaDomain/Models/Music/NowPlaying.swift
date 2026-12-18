import Foundation

/// The system's now-playing session: the track, its playback position and the player.
public struct NowPlaying: Sendable, Equatable {
    public let track: Track
    public let isPlaying: Bool
    /// Position at `measuredAt`; the position later is derived with `elapsed(at:)`.
    public let elapsed: Duration
    public let measuredAt: Date
    public let playbackRate: Double
    /// Bundle identifier of the playing app, when the system reports one.
    public let sourceBundleID: String?
    public let artwork: Artwork?
    /// `nil` when the player does not report it.
    public let shuffleMode: ShuffleMode?
    /// `nil` when the player does not report it.
    public let repeatMode: RepeatMode?
    /// Whether the player can repeat a single track; when not, repeat only switches between off and all.
    public let supportsRepeatOne: Bool

    public init(
        track: Track,
        isPlaying: Bool,
        elapsed: Duration,
        measuredAt: Date,
        playbackRate: Double,
        sourceBundleID: String?,
        artwork: Artwork?,
        shuffleMode: ShuffleMode? = nil,
        repeatMode: RepeatMode? = nil,
        supportsRepeatOne: Bool = true
    ) {
        self.track = track
        self.isPlaying = isPlaying
        self.elapsed = elapsed
        self.measuredAt = measuredAt
        self.playbackRate = playbackRate
        self.sourceBundleID = sourceBundleID
        self.artwork = artwork
        self.shuffleMode = shuffleMode
        self.repeatMode = repeatMode
        self.supportsRepeatOne = supportsRepeatOne
    }

    /// The position at `date`: advancing with the rate while playing, frozen while paused, and kept
    /// between zero and the track's duration.
    public func elapsed(at date: Date) -> Duration {
        var position = elapsed
        if isPlaying {
            position += .seconds(date.timeIntervalSince(measuredAt) * playbackRate)
        }
        position = max(position, .zero)
        if let duration = track.duration, duration > .zero {
            position = min(position, duration)
        }
        return position
    }

    /// The played fraction at `date`; `nil` when the track has no duration.
    public func progress(at date: Date) -> Double? {
        guard let duration = track.duration, duration > .zero else { return nil }
        return elapsed(at: date) / duration
    }
}
