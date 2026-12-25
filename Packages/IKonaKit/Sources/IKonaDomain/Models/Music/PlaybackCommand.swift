/// A request to the now-playing app.
public enum PlaybackCommand: Sendable, Equatable {
    case play
    case pause
    case togglePlayPause
    case nextTrack
    case previousTrack
    /// Moves to an absolute position in the track.
    case seek(to: Duration)
    case setShuffleMode(ShuffleMode)
    case setRepeatMode(RepeatMode)
}
