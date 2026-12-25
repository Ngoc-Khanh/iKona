import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicViewModel")
struct MusicViewModelTests {
    private static let start = Date(timeIntervalSinceReferenceDate: 1_000)

    private let observeUseCase = StubObserveNowPlayingUseCase()
    private let sendUseCase = SpySendPlaybackCommandUseCase()
    private let preferencesUseCase = StubObserveMusicPreferencesUseCase()
    private let openAppUseCase = SpyOpenNowPlayingAppUseCase()
    private let viewModel: MusicViewModel

    init() {
        viewModel = MusicViewModel(
            observeNowPlayingUseCase: observeUseCase,
            sendPlaybackCommandUseCase: sendUseCase,
            observeMusicPreferencesUseCase: preferencesUseCase,
            observeAudioLevelsUseCase: StubObserveAudioLevelsUseCase(),
            openNowPlayingAppUseCase: openAppUseCase,
            now: { Self.start }
        )
    }

    private static func session(
        isPlaying: Bool = true,
        elapsed: Duration = .seconds(65),
        duration: Duration? = .seconds(195),
        artist: String? = "Artist",
        shuffleMode: ShuffleMode? = nil,
        repeatMode: RepeatMode? = nil,
        supportsRepeatOne: Bool = true,
        sourceBundleID: String? = nil
    ) -> NowPlaying {
        NowPlaying(
            track: Track(title: "Song", artist: artist, album: nil, duration: duration),
            isPlaying: isPlaying,
            elapsed: elapsed,
            measuredAt: start,
            playbackRate: isPlaying ? 1 : 0,
            sourceBundleID: sourceBundleID,
            artwork: nil,
            shuffleMode: shuffleMode,
            repeatMode: repeatMode,
            supportsRepeatOne: supportsRepeatOne
        )
    }

    private func show(_ nowPlaying: NowPlaying?) async -> Task<Void, Never> {
        let task = Task { await viewModel.observe() }
        observeUseCase.send(nowPlaying)
        _ = await eventually { viewModel.nowPlaying == nowPlaying }
        return task
    }

    @Test("observing publishes each session")
    func observe() async {
        let task = await show(Self.session())
        #expect(viewModel.title == "Song")
        #expect(viewModel.artist == "Artist")
        observeUseCase.send(nil)
        #expect(await eventually { viewModel.nowPlaying == nil })
        #expect(viewModel.title == nil)
        task.cancel()
    }

    @Test("transport buttons send their commands")
    func transport() async {
        let task = await show(Self.session())
        await viewModel.togglePlayPause()
        await viewModel.nextTrack()
        await viewModel.previousTrack()
        #expect(sendUseCase.commands == [.togglePlayPause, .nextTrack, .previousTrack])
        task.cancel()
    }

    @Test("play/pause flips at once and freezes the position at the toggle")
    func optimisticToggle() async {
        let task = await show(Self.session(isPlaying: true))
        await viewModel.togglePlayPause()
        #expect(viewModel.nowPlaying?.isPlaying == false)
        #expect(viewModel.nowPlaying?.elapsed(at: Self.start.addingTimeInterval(30)) == .seconds(65))
        task.cancel()
    }

    @Test("a refused play/pause restores the previous state")
    func toggleFailure() async {
        sendUseCase.failAll()
        let task = await show(Self.session(isPlaying: true))
        await viewModel.togglePlayPause()
        #expect(viewModel.nowPlaying?.isPlaying == true)
        task.cancel()
    }

    @Test("seeking converts the fraction to a clamped position", arguments: [
        (0.5, Duration.milliseconds(97_500)), (-1, .zero), (2, .seconds(195)),
    ])
    func seek(fraction: Double, position: Duration) async {
        let task = await show(Self.session())
        await viewModel.seek(toFraction: fraction)
        #expect(sendUseCase.commands == [.seek(to: position)])
        #expect(viewModel.nowPlaying?.elapsed(at: Self.start) == position)
        task.cancel()
    }

    @Test("seeking is ignored without a known duration")
    func seekWithoutDuration() async {
        let task = await show(Self.session(duration: nil))
        await viewModel.seek(toFraction: 0.5)
        #expect(sendUseCase.commands.isEmpty)
        task.cancel()
    }

    @Test("time texts show elapsed and remaining minutes and seconds")
    func timeTexts() async {
        let task = await show(Self.session(elapsed: .seconds(65), duration: .seconds(195)))
        #expect(viewModel.elapsedText(at: Self.start) == "1:05")
        #expect(viewModel.remainingText(at: Self.start) == "-2:10")
        #expect(viewModel.progress(at: Self.start) == 65.0 / 195.0)
        #expect(viewModel.elapsedText(at: Self.start.addingTimeInterval(3_600)) == "3:15")
        task.cancel()
    }

    @Test("time texts reach hours and stay empty without a duration")
    func longAndUnknownTimes() async {
        let task = await show(Self.session(elapsed: .seconds(3_725), duration: nil))
        #expect(viewModel.elapsedText(at: Self.start) == "1:02:05")
        #expect(viewModel.remainingText(at: Self.start) == nil)
        #expect(viewModel.progress(at: Self.start) == nil)
        task.cancel()
    }

    @Test("nothing playing gives no texts")
    func empty() {
        #expect(viewModel.elapsedText(at: Self.start) == nil)
        #expect(viewModel.isPlaying == false)
        #expect(viewModel.artworkImage == nil)
    }

    // MARK: - Accessory

    @Test("the accessory follows the music preferences")
    func accessoryFollowsPreferences() async {
        #expect(viewModel.accessory == .shuffle)
        let task = Task { await viewModel.observe() }
        preferencesUseCase.send(MusicPreferences(accessory: .repeat))
        #expect(await eventually { viewModel.accessory == .repeat })
        task.cancel()
    }

    @Test("shuffle toggles at once and sends the new mode")
    func toggleShuffle() async {
        let task = await show(Self.session(shuffleMode: .off))
        await viewModel.toggleShuffle()
        #expect(viewModel.shuffleMode == .on)
        #expect(sendUseCase.commands == [.setShuffleMode(.on)])
        task.cancel()
    }

    @Test("repeat cycles at once and sends the new mode")
    func cycleRepeat() async {
        let task = await show(Self.session(repeatMode: .all))
        await viewModel.cycleRepeat()
        #expect(viewModel.repeatMode == .one)
        #expect(sendUseCase.commands == [.setRepeatMode(.one)])
        task.cancel()
    }

    @Test("repeat skips one when the player cannot repeat a single track")
    func cycleRepeatWithoutOne() async {
        let task = await show(Self.session(repeatMode: .all, supportsRepeatOne: false))
        await viewModel.cycleRepeat()
        #expect(viewModel.repeatMode == .off)
        #expect(sendUseCase.commands == [.setRepeatMode(.off)])
        task.cancel()
    }

    @Test("a refused mode change restores the previous mode")
    func modeFailure() async {
        sendUseCase.failAll()
        let task = await show(Self.session(shuffleMode: .on, repeatMode: .off))
        await viewModel.toggleShuffle()
        await viewModel.cycleRepeat()
        #expect(viewModel.shuffleMode == .on)
        #expect(viewModel.repeatMode == .off)
        task.cancel()
    }

    @Test("modes the player does not report cannot be changed")
    func unreportedModes() async {
        let task = await show(Self.session())
        await viewModel.toggleShuffle()
        await viewModel.cycleRepeat()
        #expect(sendUseCase.commands.isEmpty)
        #expect(!viewModel.isAccessoryAvailable)
        task.cancel()
    }

    @Test("the repeat accessory stays hidden, even when the player reports repeat")
    func repeatAccessoryHidden() async {
        let task = await show(Self.session(shuffleMode: .on, repeatMode: .all))
        preferencesUseCase.send(MusicPreferences(accessory: .repeat))
        #expect(await eventually { viewModel.accessory == .repeat })
        #expect(!viewModel.isAccessoryAvailable)
        task.cancel()
    }

    // MARK: - Opening the player

    @Test("opening the player brings the playing app forward")
    func openPlayer() async {
        let task = await show(Self.session(sourceBundleID: "com.spotify.client"))
        #expect(viewModel.canOpenPlayer)
        await viewModel.openPlayer()
        #expect(openAppUseCase.bundleIDs == ["com.spotify.client"])
        task.cancel()
    }

    @Test("without a known app, or with nothing playing, there is nothing to open")
    func openPlayerWithoutApp() async {
        #expect(!viewModel.canOpenPlayer)
        await viewModel.openPlayer()
        let task = await show(Self.session())
        #expect(!viewModel.canOpenPlayer)
        await viewModel.openPlayer()
        #expect(openAppUseCase.bundleIDs.isEmpty)
        task.cancel()
    }

    @Test("an app that cannot be opened leaves the session as it was")
    func openPlayerFails() async {
        openAppUseCase.failAll()
        let session = Self.session(sourceBundleID: "com.apple.Music")
        let task = await show(session)
        await viewModel.openPlayer()
        #expect(viewModel.nowPlaying == session)
        task.cancel()
    }

    @Test("play/pause keeps the reported modes")
    func toggleKeepsModes() async {
        let task = await show(Self.session(shuffleMode: .on, repeatMode: .one))
        await viewModel.togglePlayPause()
        #expect(viewModel.shuffleMode == .on)
        #expect(viewModel.repeatMode == .one)
        task.cancel()
    }

    @Test("the song id changes with the song, not with a late artist, album or artwork")
    func songID() async {
        func session(title: String, artist: String? = "Artist", album: String? = nil, artworkID: String) -> NowPlaying {
            NowPlaying(
                track: Track(title: title, artist: artist, album: album, duration: nil),
                isPlaying: true,
                elapsed: .zero,
                measuredAt: Self.start,
                playbackRate: 1,
                sourceBundleID: nil,
                artwork: Artwork(id: artworkID, data: Data())
            )
        }
        #expect(viewModel.songID == nil)
        let task = await show(session(title: "Song", artist: nil, artworkID: "icon"))
        let firstID = viewModel.songID
        observeUseCase.send(session(title: "Song", album: "Album", artworkID: "high"))
        #expect(await eventually { viewModel.nowPlaying?.artwork?.id == "high" })
        #expect(viewModel.songID == firstID)
        observeUseCase.send(session(title: "Song", artist: "Other singer", artworkID: "cover"))
        #expect(await eventually { viewModel.artist == "Other singer" })
        let coverID = viewModel.songID
        #expect(coverID != firstID)
        observeUseCase.send(session(title: "Next song", artist: "Other singer", artworkID: "cover"))
        #expect(await eventually { viewModel.title == "Next song" })
        #expect(viewModel.songID != coverID)
        #expect(viewModel.songID != nil)
        task.cancel()
    }
}
