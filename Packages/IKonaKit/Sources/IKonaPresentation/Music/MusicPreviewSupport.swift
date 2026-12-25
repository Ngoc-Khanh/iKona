#if DEBUG
import Foundation
import IKonaApplication
import IKonaDomain

/// Use case doubles that feed the Music `#Preview`s with fixed values.
public enum MusicPreviewSupport {
    public static let playing = NowPlaying(
        track: Track(title: "Midnight City", artist: "M83", album: "Hurry Up, We're Dreaming", duration: .seconds(243)),
        isPlaying: true,
        elapsed: .seconds(74),
        measuredAt: .now,
        playbackRate: 1,
        sourceBundleID: "com.apple.Music",
        artwork: nil,
        shuffleMode: .on,
        repeatMode: .off
    )

    public static func viewModel(_ nowPlaying: NowPlaying?) -> MusicViewModel {
        viewModel(observing: AsyncStream { $0.yield(nowPlaying) })
    }

    static func viewModel(observing stream: AsyncStream<NowPlaying?>) -> MusicViewModel {
        MusicViewModel(
            observeNowPlayingUseCase: FixedNowPlayingUseCase(stream: stream),
            sendPlaybackCommandUseCase: IgnoredPlaybackCommandUseCase(),
            observeMusicPreferencesUseCase: FixedMusicPreferencesUseCase(),
            observeAudioLevelsUseCase: SilentAudioLevelsUseCase(),
            openNowPlayingAppUseCase: IgnoredOpenNowPlayingAppUseCase()
        )
    }

    static let output = AudioOutput(
        devices: [
            AudioOutputDevice(id: "speakers", name: "MacBook Pro Speakers", transport: .builtIn),
            AudioOutputDevice(id: "airpods", name: "AirPods Pro", transport: .bluetooth),
            AudioOutputDevice(id: "living-room", name: "Living Room", transport: .airPlay),
        ],
        currentDeviceID: "speakers",
        volume: 0.6,
        isMuted: false
    )

    public static func outputViewModel() -> MusicOutputViewModel {
        MusicOutputViewModel(
            observeAudioOutputUseCase: FixedAudioOutputUseCase(output: output),
            setOutputVolumeUseCase: IgnoredOutputVolumeUseCase(),
            selectOutputDeviceUseCase: IgnoredOutputDeviceUseCase()
        )
    }

    static func settingsViewModel() -> MusicSettingsViewModel {
        MusicSettingsViewModel(
            observeMusicPreferencesUseCase: FixedMusicPreferencesUseCase(),
            updateMusicPreferencesUseCase: IgnoredMusicPreferencesUseCase(),
            observeMediaKeyAccessUseCase: FixedMediaKeyAccessUseCase(),
            requestMediaKeyAccessUseCase: IgnoredMediaKeyAccessRequestUseCase()
        )
    }

    static func mediaKeyViewModel(
        observing stream: AsyncStream<MediaKey> = AsyncStream { _ in },
        preferences: AsyncStream<MusicPreferences> = AsyncStream { $0.yield(.default) }
    ) -> MusicMediaKeyViewModel {
        MusicMediaKeyViewModel(
            observeMediaKeysUseCase: FixedMediaKeysUseCase(stream: stream),
            observeMusicPreferencesUseCase: FixedMusicPreferencesUseCase(stream: preferences)
        )
    }
}

private struct FixedMediaKeysUseCase: ObserveMediaKeysUseCase {
    let stream: AsyncStream<MediaKey>

    func execute(_ command: Void) async throws -> ObserveMediaKeysResult {
        ObserveMediaKeysResult(presses: stream)
    }
}

private struct FixedMediaKeyAccessUseCase: ObserveMediaKeyAccessUseCase {
    func execute(_ command: Void) async throws -> ObserveMediaKeyAccessResult {
        ObserveMediaKeyAccessResult(isGranted: AsyncStream { $0.yield(false) })
    }
}

private struct IgnoredMediaKeyAccessRequestUseCase: RequestMediaKeyAccessUseCase {
    func execute(_ command: Void) async throws {}
}

private struct FixedMusicPreferencesUseCase: ObserveMusicPreferencesUseCase {
    var stream: AsyncStream<MusicPreferences> = AsyncStream { $0.yield(.default) }

    func execute(_ command: Void) async throws -> ObserveMusicPreferencesResult {
        ObserveMusicPreferencesResult(preferences: stream)
    }
}

private struct IgnoredMusicPreferencesUseCase: UpdateMusicPreferencesUseCase {
    func execute(_ command: UpdateMusicPreferencesCommand) async throws {}
}

private struct FixedAudioOutputUseCase: ObserveAudioOutputUseCase {
    let output: AudioOutput

    func execute(_ command: Void) async throws -> ObserveAudioOutputResult {
        ObserveAudioOutputResult(output: AsyncStream { $0.yield(output) })
    }
}

private struct IgnoredOutputVolumeUseCase: SetOutputVolumeUseCase {
    func execute(_ command: SetOutputVolumeCommand) async throws {}
}

private struct IgnoredOutputDeviceUseCase: SelectOutputDeviceUseCase {
    func execute(_ command: SelectOutputDeviceCommand) async throws {}
}

private struct FixedNowPlayingUseCase: ObserveNowPlayingUseCase {
    let stream: AsyncStream<NowPlaying?>

    func execute(_ command: Void) async throws -> ObserveNowPlayingResult {
        ObserveNowPlayingResult(nowPlaying: stream)
    }
}

private struct SilentAudioLevelsUseCase: ObserveAudioLevelsUseCase {
    func execute(_ command: ObserveAudioLevelsCommand) async throws -> ObserveAudioLevelsResult {
        ObserveAudioLevelsResult(levels: AsyncStream { $0.finish() })
    }
}

private struct IgnoredPlaybackCommandUseCase: SendPlaybackCommandUseCase {
    func execute(_ command: SendPlaybackCommandCommand) async throws {}
}

private struct IgnoredOpenNowPlayingAppUseCase: OpenNowPlayingAppUseCase {
    func execute(_ command: OpenNowPlayingAppCommand) async throws {}
}
#endif
