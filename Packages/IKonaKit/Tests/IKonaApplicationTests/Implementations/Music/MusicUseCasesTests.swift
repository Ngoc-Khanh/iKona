import IKonaApplication
import IKonaApplicationTestSupport
import IKonaDomain
import Testing

@Suite("Music use cases")
struct MusicUseCasesTests {
    private let source = FakeNowPlayingSource()

    @Test("observing streams the source's current session and its changes")
    func observe() async throws {
        await source.publish(MusicFixtures.nowPlaying(isPlaying: true))
        let result = try await DefaultObserveNowPlayingUseCase(nowPlayingSource: source).execute()
        var iterator = result.nowPlaying.makeAsyncIterator()
        #expect(await iterator.next() == MusicFixtures.nowPlaying(isPlaying: true))
        await source.publish(nil)
        #expect(await iterator.next() == .some(nil))
    }

    @Test("a playback command goes to the source", arguments: [
        PlaybackCommand.togglePlayPause, .nextTrack, .previousTrack, .seek(to: .seconds(42)),
        .setShuffleMode(.on), .setRepeatMode(.one),
    ])
    func send(command: PlaybackCommand) async throws {
        try await DefaultSendPlaybackCommandUseCase(nowPlayingSource: source)
            .execute(SendPlaybackCommandCommand(command: command))
        #expect(await source.sentCommands == [command])
    }

    @Test("a refused command surfaces the source's error")
    func sendFails() async {
        await source.failCommands()
        await #expect(throws: MusicError.commandFailed) {
            try await DefaultSendPlaybackCommandUseCase(nowPlayingSource: source)
                .execute(SendPlaybackCommandCommand(command: .play))
        }
    }

    @Test("opening the playing app brings it forward and passes its failure on")
    func openNowPlayingApp() async throws {
        let activator = SpyAppActivator()
        try await DefaultOpenNowPlayingAppUseCase(appActivator: activator)
            .execute(OpenNowPlayingAppCommand(bundleID: "com.spotify.client"))
        #expect(await activator.activatedBundleIDs == ["com.spotify.client"])

        let failing = DefaultOpenNowPlayingAppUseCase(appActivator: SpyAppActivator(fails: true))
        await #expect(throws: MusicError.playerUnavailable) {
            try await failing.execute(OpenNowPlayingAppCommand(bundleID: "com.apple.Music"))
        }
    }
}
