import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicViewModel audio levels")
struct MusicViewModelAudioLevelsTests {
    private let observeUseCase = StubObserveNowPlayingUseCase()
    private let preferencesUseCase = StubObserveMusicPreferencesUseCase()
    private let levelsUseCase = StubObserveAudioLevelsUseCase()
    private let viewModel: MusicViewModel

    init() {
        viewModel = MusicViewModel(
            observeNowPlayingUseCase: observeUseCase,
            sendPlaybackCommandUseCase: SpySendPlaybackCommandUseCase(),
            observeMusicPreferencesUseCase: preferencesUseCase,
            observeAudioLevelsUseCase: levelsUseCase,
            openNowPlayingAppUseCase: SpyOpenNowPlayingAppUseCase()
        )
    }

    private static func session(isPlaying: Bool, sourceBundleID: String?) -> NowPlaying {
        NowPlaying(
            track: Track(title: "Song", artist: nil, album: nil, duration: nil),
            isPlaying: isPlaying, elapsed: .zero, measuredAt: .now, playbackRate: isPlaying ? 1 : 0,
            sourceBundleID: sourceBundleID, artwork: nil, shuffleMode: nil, repeatMode: nil,
            supportsRepeatOne: false
        )
    }

    @Test("follows the playing app only while the setting is on and music plays", arguments: [
        (true, true, "com.apple.Music", "com.apple.Music"),
        (false, true, "com.apple.Music", nil),
        (true, false, "com.apple.Music", nil),
        (true, true, nil, nil),
    ] as [(Bool, Bool, String?, String?)])
    func bundleID(followsAudio: Bool, isPlaying: Bool, source: String?, expected: String?) async {
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        preferencesUseCase.send(MusicPreferences(accessory: .none, followsAudio: followsAudio))
        observeUseCase.send(Self.session(isPlaying: isPlaying, sourceBundleID: source))
        #expect(await eventually {
            viewModel.accessory == .none && viewModel.nowPlaying != nil && viewModel.audioLevelsBundleID == expected
        })
    }

    @Test("passes on every set of levels, and the return to the loop")
    func follow() async {
        let loud = AudioLevels(bands: [1, 1, 1, 1, 1])
        levelsUseCase.send(loud)
        levelsUseCase.send(nil)
        levelsUseCase.finish()
        var shown: [AudioLevels?] = []
        await viewModel.followAudioLevels(of: "com.apple.Music") { shown.append($0) }
        #expect(shown == [loud, nil])
        #expect(levelsUseCase.bundleIDs == ["com.apple.Music"])
    }
}
