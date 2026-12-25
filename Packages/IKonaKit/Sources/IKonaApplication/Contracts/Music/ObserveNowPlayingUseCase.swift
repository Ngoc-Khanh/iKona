import IKonaDomain

public struct ObserveNowPlayingResult: Sendable {
    /// The current session first, then every change; `nil` when nothing is playing.
    public let nowPlaying: AsyncStream<NowPlaying?>

    public init(nowPlaying: AsyncStream<NowPlaying?>) {
        self.nowPlaying = nowPlaying
    }
}

/// Streams the system's now-playing session.
public protocol ObserveNowPlayingUseCase: UseCase<Void, ObserveNowPlayingResult> {}
