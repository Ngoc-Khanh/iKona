import Foundation
import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicViewModel media key peek")
struct MusicViewModelMediaKeyPeekTests {
    private nonisolated static let start = Date(timeIntervalSinceReferenceDate: 1_000)

    private let observeUseCase = StubObserveNowPlayingUseCase()
    private let preferencesUseCase = StubObserveMusicPreferencesUseCase()
    private let viewModel: MusicViewModel

    init() {
        viewModel = MusicViewModel(
            observeNowPlayingUseCase: observeUseCase,
            sendPlaybackCommandUseCase: SpySendPlaybackCommandUseCase(),
            observeMusicPreferencesUseCase: preferencesUseCase,
            observeAudioLevelsUseCase: StubObserveAudioLevelsUseCase(),
            openNowPlayingAppUseCase: SpyOpenNowPlayingAppUseCase(),
            now: { Self.start }
        )
    }

    private nonisolated static func session(
        title: String = "Dreams",
        artist: String? = "Ziv Zaifman",
        album: String? = "The Greatest Showman",
        isPlaying: Bool = true
    ) -> NowPlaying {
        NowPlaying(
            track: Track(title: title, artist: artist, album: album, duration: .seconds(180)),
            isPlaying: isPlaying,
            elapsed: .zero,
            measuredAt: start,
            playbackRate: isPlaying ? 1 : 0,
            sourceBundleID: nil,
            artwork: nil,
            shuffleMode: nil,
            repeatMode: nil
        )
    }

    private func observe(quickPeek: MusicQuickPeek = .default) async -> Task<Void, Never> {
        let task = Task { await viewModel.observe() }
        preferencesUseCase.send(MusicPreferences(accessory: .shuffle, quickPeek: quickPeek))
        _ = await eventually { viewModel.quickPeek == quickPeek }
        return task
    }

    private func play(_ nowPlaying: NowPlaying?) async {
        observeUseCase.send(nowPlaying)
        _ = await eventually { viewModel.nowPlaying == nowPlaying }
    }

    @Test("a media key press starts the peek out of sight until the key's ear is out")
    func mediaKeyPeekWaitsForReveal() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        viewModel.endTrackPeek(id: try #require(viewModel.trackPeekID))

        let hold = viewModel.peekAtMediaKey()
        let pressPeek = try #require(viewModel.trackPeekID)
        #expect(!viewModel.isPeekShown)

        viewModel.revealMediaKeyPeek(hold)
        #expect(viewModel.isPeekShown)

        await play(Self.session(title: "A Million Dreams"))
        let songPeek = try #require(viewModel.trackPeekID)
        #expect(songPeek != pressPeek)
        viewModel.endTrackPeek(id: pressPeek)
        #expect(viewModel.isPeekShown)
    }

    @Test("a new song that arrives before the ear is out waits for it too")
    func earlySongWaitsForReveal() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        viewModel.endTrackPeek(id: try #require(viewModel.trackPeekID))

        let hold = viewModel.peekAtMediaKey()
        await play(Self.session(title: "A Million Dreams"))
        #expect(!viewModel.isPeekShown)

        viewModel.revealMediaKeyPeek(hold)
        #expect(viewModel.isPeekShown)
        #expect(viewModel.peekText == "A Million Dreams \u{2219} Ziv Zaifman")
    }

    @Test("an older press's reveal leaves a newer press's peek waiting for its own ear")
    func staleRevealIsIgnored() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        viewModel.endTrackPeek(id: try #require(viewModel.trackPeekID))

        let first = viewModel.peekAtMediaKey()
        let second = viewModel.peekAtMediaKey()
        viewModel.revealMediaKeyPeek(first)
        #expect(!viewModel.isPeekShown)

        viewModel.revealMediaKeyPeek(second)
        #expect(viewModel.isPeekShown)
    }

    @Test("a press while the peek already shows keeps it in sight")
    func pressDuringPeekKeepsIt() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        #expect(viewModel.isPeekShown)

        _ = viewModel.peekAtMediaKey()

        #expect(viewModel.isPeekShown)
    }

    @Test("a media key press does not peek while paused")
    func mediaKeyWhilePausedDoesNotPeek() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        viewModel.endTrackPeek(id: try #require(viewModel.trackPeekID))
        await play(Self.session(isPlaying: false))

        _ = viewModel.peekAtMediaKey()

        #expect(!viewModel.isPeeking)
    }

    @Test("a media key press does not peek when quick peek or its track change option is off", arguments: [
        MusicQuickPeek(isEnabled: false, showsOnTrackChange: true, duration: .seconds(2)),
        MusicQuickPeek(isEnabled: true, showsOnTrackChange: false, duration: .seconds(2)),
    ])
    func mediaKeyPeekFollowsPreferences(quickPeek: MusicQuickPeek) async {
        let task = await observe(quickPeek: quickPeek)
        defer { task.cancel() }
        await play(Self.session())

        _ = viewModel.peekAtMediaKey()

        #expect(!viewModel.isPeeking)
    }

    @Test("a press that opens no peek holds nothing back from the artwork")
    func pressWithoutPeekHoldsNothing() async {
        let task = await observe(quickPeek: MusicQuickPeek(isEnabled: true, showsOnTrackChange: false, duration: .seconds(2)))
        defer { task.cancel() }
        await play(Self.session())

        _ = viewModel.peekAtMediaKey()
        viewModel.beginArtworkPeek()

        #expect(viewModel.isPeekShown)
    }
}
