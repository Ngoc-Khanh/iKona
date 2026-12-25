import Foundation
import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicViewModel quick peek")
struct MusicViewModelQuickPeekTests {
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

    @Test("nothing peeks before a track plays")
    func initialState() {
        #expect(!viewModel.isPeeking)
        #expect(viewModel.trackPeekID == nil)
        #expect(viewModel.peekText == nil)
    }

    @Test("a new track peeks until the view ends that peek")
    func newTrackPeeks() async throws {
        let task = await observe()
        defer { task.cancel() }

        await play(Self.session())
        let id = try #require(viewModel.trackPeekID)
        #expect(viewModel.isPeeking)

        viewModel.endTrackPeek(id: id)
        #expect(!viewModel.isPeeking)
        #expect(viewModel.trackPeekID == nil)
    }

    @Test("the peek is shown only while there is a track to show")
    func peekShownNeedsTrack() async throws {
        let task = await observe()
        defer { task.cancel() }

        await play(Self.session())
        let id = try #require(viewModel.trackPeekID)
        #expect(viewModel.isPeekShown)

        // The player quit while its peek was still pending.
        await play(nil)
        #expect(viewModel.isPeeking)
        #expect(!viewModel.isPeekShown)
        viewModel.endTrackPeek(id: id)
        #expect(!viewModel.isPeekShown)
    }

    @Test("pausing or resuming the same track does not peek again")
    func sameTrackDoesNotPeek() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        viewModel.endTrackPeek(id: try #require(viewModel.trackPeekID))

        await play(Self.session(isPlaying: false))
        await play(Self.session())

        #expect(viewModel.trackPeekID == nil)
    }

    @Test("an album filled in after the song starts does not peek again")
    func lateAlbumDoesNotPeek() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session(album: nil))
        let id = try #require(viewModel.trackPeekID)

        await play(Self.session())

        #expect(viewModel.trackPeekID == id)
    }

    @Test("an artist filled in after the title does not peek again")
    func lateArtistDoesNotPeek() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session(artist: nil))
        let id = try #require(viewModel.trackPeekID)

        await play(Self.session())

        #expect(viewModel.trackPeekID == id)
    }

    @Test("a track already loaded while paused does not peek when it resumes")
    func pausedTrackResumesWithoutPeek() async {
        let task = await observe()
        defer { task.cancel() }

        await play(Self.session(isPlaying: false))
        await play(Self.session())

        #expect(viewModel.trackPeekID == nil)
    }

    @Test("a new track that arrives paused peeks once it plays")
    func newTrackPeeksWhenItPlays() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        viewModel.endTrackPeek(id: try #require(viewModel.trackPeekID))

        await play(Self.session(title: "A Million Dreams", isPlaying: false))
        #expect(viewModel.trackPeekID == nil)
        await play(Self.session(title: "A Million Dreams"))

        #expect(viewModel.trackPeekID != nil)
    }

    @Test("ending an older peek leaves the next track's peek showing")
    func stalePeekEndIsIgnored() async throws {
        let task = await observe()
        defer { task.cancel() }
        await play(Self.session())
        let first = try #require(viewModel.trackPeekID)

        await play(Self.session(title: "A Million Dreams"))
        viewModel.endTrackPeek(id: first)

        #expect(viewModel.trackPeekID != nil)
        #expect(viewModel.isPeeking)
    }

    @Test("new tracks do not peek when quick peek or its track change option is off", arguments: [
        MusicQuickPeek(isEnabled: false, showsOnTrackChange: true, duration: .seconds(2)),
        MusicQuickPeek(isEnabled: true, showsOnTrackChange: false, duration: .seconds(2)),
    ])
    func trackPeekFollowsPreferences(quickPeek: MusicQuickPeek) async {
        let task = await observe(quickPeek: quickPeek)
        defer { task.cancel() }

        await play(Self.session())

        #expect(!viewModel.isPeeking)
    }

    @Test("resting on the artwork peeks until the pointer leaves it")
    func artworkPeek() async {
        let task = await observe(quickPeek: MusicQuickPeek(isEnabled: true, showsOnTrackChange: false, duration: .seconds(2)))
        defer { task.cancel() }
        await play(Self.session())

        viewModel.beginArtworkPeek()
        #expect(viewModel.isPeeking)

        viewModel.endArtworkPeek()
        #expect(!viewModel.isPeeking)
    }

    @Test("the artwork does not peek when quick peek is off or nothing plays")
    func artworkPeekNeedsTrackAndPreference() async {
        viewModel.beginArtworkPeek()
        #expect(!viewModel.isPeeking)

        let task = await observe(quickPeek: MusicQuickPeek(isEnabled: false, showsOnTrackChange: true, duration: .seconds(2)))
        defer { task.cancel() }
        await play(Self.session())
        viewModel.beginArtworkPeek()
        #expect(!viewModel.isPeeking)
    }

    @Test("the peek reads title and artist without the album or a channel's Topic suffix", arguments: [
        (session(), "Dreams \u{2219} Ziv Zaifman"),
        (session(artist: nil), "Dreams"),
        (session(album: nil), "Dreams \u{2219} Ziv Zaifman"),
        (session(artist: "Ziv Zaifman - Topic"), "Dreams \u{2219} Ziv Zaifman"),
        (session(artist: " - Topic"), "Dreams"),
    ])
    func peekText(nowPlaying: NowPlaying, expected: String) async {
        let task = await observe()
        defer { task.cancel() }

        await play(nowPlaying)

        #expect(viewModel.peekText == expected)
    }
}
