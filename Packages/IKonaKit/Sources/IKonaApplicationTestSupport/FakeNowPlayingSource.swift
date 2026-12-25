import Foundation
import IKonaDomain

/// Replays the current session, then broadcasts changes to every subscriber. Records sent commands.
public actor FakeNowPlayingSource: NowPlayingSource {
    private var current: NowPlaying?
    private var continuations: [UUID: AsyncStream<NowPlaying?>.Continuation] = [:]
    private let subscriptions = AsyncStream<Void>.makeStream()
    public private(set) var sentCommands: [PlaybackCommand] = []
    private var failsCommands = false

    public init() {}

    public func nowPlayingChanges() -> AsyncStream<NowPlaying?> {
        let id = UUID()
        let (stream, continuation) = AsyncStream<NowPlaying?>.makeStream()
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(id) }
        }
        continuations[id] = continuation
        continuation.yield(current)
        subscriptions.continuation.yield(())
        return stream
    }

    public func send(_ command: PlaybackCommand) throws {
        if failsCommands { throw MusicError.commandFailed }
        sentCommands.append(command)
    }

    public func failCommands() {
        failsCommands = true
    }

    public func waitForSubscription() async {
        var iterator = subscriptions.stream.makeAsyncIterator()
        _ = await iterator.next()
    }

    public func publish(_ nowPlaying: NowPlaying?) {
        current = nowPlaying
        for continuation in continuations.values { continuation.yield(nowPlaying) }
    }

    public func finish() {
        for continuation in continuations.values { continuation.finish() }
        continuations.removeAll()
    }

    private func removeSubscriber(_ id: UUID) {
        continuations.removeValue(forKey: id)
    }
}
