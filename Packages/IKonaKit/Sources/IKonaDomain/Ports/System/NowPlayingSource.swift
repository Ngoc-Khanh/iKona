/// The system's now-playing session and its transport controls. Implemented in IKonaInfrastructure.
public protocol NowPlayingSource: Sendable {
    /// The current session first, then one element per change; `nil` when nothing is playing.
    /// Each call returns a new stream. Nothing is observed while no stream is subscribed.
    func nowPlayingChanges() async -> AsyncStream<NowPlaying?>

    /// Sends `command` to the now-playing app. Throws `MusicError`.
    func send(_ command: PlaybackCommand) async throws
}
