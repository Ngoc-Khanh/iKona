import Foundation
import IKonaDomain

/// Replays the current session, then broadcasts changes to every subscriber. Records sent commands.
actor FakeNowPlayingSource: NowPlayingSource {
    private var current: NowPlaying?
    private var continuations: [UUID: AsyncStream<NowPlaying?>.Continuation] = [:]
    private let subscriptions = AsyncStream<Void>.makeStream()
    private(set) var sentCommands: [PlaybackCommand] = []
    private var failsCommands = false

    func nowPlayingChanges() -> AsyncStream<NowPlaying?> {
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

    func send(_ command: PlaybackCommand) throws {
        if failsCommands { throw MusicError.commandFailed }
        sentCommands.append(command)
    }

    func failCommands() {
        failsCommands = true
    }

    func waitForSubscription() async {
        var iterator = subscriptions.stream.makeAsyncIterator()
        _ = await iterator.next()
    }

    func publish(_ nowPlaying: NowPlaying?) {
        current = nowPlaying
        for continuation in continuations.values { continuation.yield(nowPlaying) }
    }

    func finish() {
        for continuation in continuations.values { continuation.finish() }
        continuations.removeAll()
    }

    private func removeSubscriber(_ id: UUID) {
        continuations.removeValue(forKey: id)
    }
}

/// Values shared by the Music use case tests.
enum MusicFixtures {
    static func nowPlaying(title: String = "Song", isPlaying: Bool) -> NowPlaying {
        NowPlaying(
            track: Track(title: title, artist: "Artist", album: nil, duration: .seconds(200)),
            isPlaying: isPlaying,
            elapsed: .seconds(10),
            measuredAt: IslandFixtures.start,
            playbackRate: isPlaying ? 1 : 0,
            sourceBundleID: "com.example.player",
            artwork: nil
        )
    }
}

/// Records the apps it was asked to bring forward.
actor SpyAppActivator: AppActivator {
    private(set) var activatedBundleIDs: [String] = []
    private let fails: Bool

    init(fails: Bool = false) { self.fails = fails }

    func activate(bundleID: String) throws {
        activatedBundleIDs.append(bundleID)
        if fails { throw MusicError.playerUnavailable }
    }
}
