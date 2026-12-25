import Foundation
import IKonaDomain
@testable import IKonaInfrastructure
import Testing

@MainActor
@Suite("AppleEventsNowPlayingSource")
struct AppleEventsNowPlayingSourceTests {
    private let base = FakeNowPlayingSource()
    private let scripting = StubPlayerModeScripting()
    private let source: AppleEventsNowPlayingSource
    private let received = Received()

    init() {
        source = AppleEventsNowPlayingSource(wrapping: base, scripting: scripting)
    }

    /// The last value a stream delivered.
    @MainActor
    private final class Received {
        var latest: NowPlaying??
    }

    private static func session(
        from bundleID: String?,
        shuffleMode: ShuffleMode? = nil,
        isPlaying: Bool = true
    ) -> NowPlaying {
        NowPlaying(
            track: Track(title: "Song", artist: "Artist", album: nil, duration: .seconds(200)),
            isPlaying: isPlaying,
            elapsed: .zero,
            measuredAt: Date(timeIntervalSinceReferenceDate: 0),
            playbackRate: 1,
            sourceBundleID: bundleID,
            artwork: nil,
            shuffleMode: shuffleMode
        )
    }

    private func observe() async -> Task<Void, Never> {
        let stream = await source.nowPlayingChanges()
        let received = received
        return Task { @MainActor in
            for await value in stream { received.latest = value }
        }
    }

    private var latest: NowPlaying? { received.latest ?? nil }

    @Test("Spotify's session gets the modes Spotify reports, without repeating one track if it cannot")
    func spotifyModes() async {
        await scripting.set(modes: PlayerModes(shuffleMode: .on, repeatMode: .all))
        await scripting.set(supportsRepeatOne: false)
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID))
        #expect(await eventually { latest?.shuffleMode == .on && latest?.repeatMode == .all })
        #expect(latest?.supportsRepeatOne == false)
        task.cancel()
    }

    @Test("Music's session can repeat one track")
    func musicModes() async {
        await scripting.set(modes: PlayerModes(shuffleMode: .off, repeatMode: .one))
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.music.bundleID))
        #expect(await eventually { latest?.repeatMode == .one })
        #expect(latest?.supportsRepeatOne == true)
        task.cancel()
    }

    @Test("other players pass through unchanged")
    func otherPlayers() async {
        let task = await observe()
        let session = Self.session(from: "com.google.Chrome", shuffleMode: .on)
        base.publish(session)
        #expect(await eventually { latest == session })
        #expect(await scripting.modeReads == 0)
        task.cancel()
    }

    @Test("before access is decided the modes read as off, so pressing the button can ask")
    func undecidedAccess() async {
        await scripting.set(permission: .undetermined)
        await scripting.set(modes: PlayerModes(shuffleMode: .on, repeatMode: .one))
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID))
        #expect(await eventually { latest?.shuffleMode == .off && latest?.repeatMode == .off })
        #expect(await scripting.modeReads == 0)
        task.cancel()
    }

    @Test("once access is denied the modes are unknown again")
    func deniedAccess() async {
        await scripting.set(modes: PlayerModes(shuffleMode: .on, repeatMode: .all))
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID))
        #expect(await eventually { latest?.shuffleMode == .on })
        await scripting.set(permission: .denied)
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID, shuffleMode: nil, isPlaying: false))
        #expect(await eventually { latest?.isPlaying == false && latest?.shuffleMode == nil })
        #expect(latest?.repeatMode == nil)
        task.cancel()
    }

    @Test("a mode command goes to the player, not MediaRemote, and the new mode is read back")
    func modeCommand() async throws {
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID))
        #expect(await eventually { latest?.shuffleMode == .off })
        try await source.send(.setShuffleMode(.on))
        #expect(await scripting.setCommands == [.setShuffleMode(.on)])
        #expect(base.commands.isEmpty)
        #expect(await eventually { latest?.shuffleMode == .on })
        task.cancel()
    }

    @Test("repeating one track is remembered, since Spotify reads it back as off")
    func rememberedRepeatOne() async throws {
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID))
        #expect(await eventually { latest?.repeatMode == .off })
        #expect(latest?.supportsRepeatOne == true)
        try await source.send(.setRepeatMode(.one))
        #expect(await eventually { latest?.repeatMode == .one })
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID, isPlaying: false))
        #expect(await eventually { latest?.isPlaying == false })
        #expect(latest?.repeatMode == .one)
        await scripting.set(modes: PlayerModes(shuffleMode: .off, repeatMode: .all))
        await scripting.postChange(of: .spotify)
        #expect(await eventually { latest?.repeatMode == .all })
        task.cancel()
    }

    @Test("when Spotify refuses to repeat one track, repeat goes off and skips one from then on")
    func refusedRepeatOne() async throws {
        await scripting.refuseRepeatOne()
        await scripting.set(modes: PlayerModes(shuffleMode: .off, repeatMode: .all))
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID))
        #expect(await eventually { latest?.repeatMode == .all })
        try await source.send(.setRepeatMode(.one))
        #expect(await scripting.setCommands == [.setRepeatMode(.off)])
        #expect(await eventually { latest?.repeatMode == .off && latest?.supportsRepeatOne == false })
        task.cancel()
    }

    @Test("a change the current player posts reads its modes again; another player's does not count")
    func playerChange() async {
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.spotify.bundleID))
        #expect(await eventually { latest?.shuffleMode == .off })
        await scripting.set(modes: PlayerModes(shuffleMode: .on, repeatMode: .off))
        await scripting.postChange(of: .music)
        await scripting.postChange(of: .spotify)
        #expect(await eventually { latest?.shuffleMode == .on })
        task.cancel()
    }

    @Test("a refused mode command throws")
    func refusedModeCommand() async {
        await scripting.failCommands()
        let task = await observe()
        base.publish(Self.session(from: ScriptablePlayer.music.bundleID))
        #expect(await eventually { latest?.repeatMode == .off })
        await #expect(throws: MusicError.commandFailed) { try await source.send(.setRepeatMode(.all)) }
        task.cancel()
    }

    @Test("transport commands and other players' mode commands go to the wrapped source")
    func otherCommands() async throws {
        let task = await observe()
        base.publish(Self.session(from: "com.google.Chrome"))
        #expect(await eventually { latest != nil })
        try await source.send(.togglePlayPause)
        try await source.send(.setShuffleMode(.on))
        #expect(base.commands == [.togglePlayPause, .setShuffleMode(.on)])
        #expect(await scripting.setCommands.isEmpty)
        task.cancel()
    }
}
