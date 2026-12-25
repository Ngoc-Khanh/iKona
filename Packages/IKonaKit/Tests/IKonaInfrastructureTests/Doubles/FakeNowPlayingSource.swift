import IKonaDomain

/// A now-playing source driven by the test: `publish(_:)` reaches every stream, commands are recorded.
@MainActor
final class FakeNowPlayingSource: NowPlayingSource {
    private(set) var commands: [PlaybackCommand] = []
    private var latest: NowPlaying?
    private var continuations: [AsyncStream<NowPlaying?>.Continuation] = []

    func nowPlayingChanges() async -> AsyncStream<NowPlaying?> {
        let (stream, continuation) = AsyncStream.makeStream(of: NowPlaying?.self)
        continuations.append(continuation)
        continuation.yield(latest)
        return stream
    }

    func send(_ command: PlaybackCommand) async throws {
        commands.append(command)
    }

    func publish(_ nowPlaying: NowPlaying?) {
        latest = nowPlaying
        continuations.forEach { $0.yield(nowPlaying) }
    }
}
