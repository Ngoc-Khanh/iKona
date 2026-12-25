import Foundation
import IKonaApplication
import IKonaData
import IKonaDomain

extension AppContainer {
    /// The Music feature's use cases: the island activity that follows playback, the session stream,
    /// transport and mode commands, opening the playing app, the music preferences, the sound output and
    /// the media keys.
    struct MusicUseCases {
        let monitorNowPlayingUseCase: any MonitorNowPlayingUseCase
        let observeNowPlayingUseCase: any ObserveNowPlayingUseCase
        let observeAudioLevelsUseCase: any ObserveAudioLevelsUseCase
        let sendPlaybackCommandUseCase: any SendPlaybackCommandUseCase
        let openNowPlayingAppUseCase: any OpenNowPlayingAppUseCase
        let observeMusicPreferencesUseCase: any ObserveMusicPreferencesUseCase
        let updateMusicPreferencesUseCase: any UpdateMusicPreferencesUseCase
        let observeAudioOutputUseCase: any ObserveAudioOutputUseCase
        let setOutputVolumeUseCase: any SetOutputVolumeUseCase
        let selectOutputDeviceUseCase: any SelectOutputDeviceUseCase
        let observeMediaKeysUseCase: any ObserveMediaKeysUseCase
        let observeMediaKeyAccessUseCase: any ObserveMediaKeyAccessUseCase
        let requestMediaKeyAccessUseCase: any RequestMediaKeyAccessUseCase

        init(
            nowPlayingSource: any NowPlayingSource,
            audioOutputSource: any AudioOutputSource,
            audioLevelSource: any AudioLevelSource,
            mediaKeySource: any MediaKeySource,
            appActivator: any AppActivator,
            timeProvider: any TimeProvider,
            island: IslandUseCases,
            // NSUserDefaults is thread-safe but is not marked Sendable in the SDK.
            userDefaults: sending UserDefaults
        ) {
            monitorNowPlayingUseCase = DefaultMonitorNowPlayingUseCase(
                nowPlayingSource: nowPlayingSource,
                timeProvider: timeProvider,
                presentIslandActivityUseCase: island.presentIslandActivityUseCase,
                dismissIslandActivityUseCase: island.dismissIslandActivityUseCase
            )
            observeNowPlayingUseCase = DefaultObserveNowPlayingUseCase(nowPlayingSource: nowPlayingSource)
            observeAudioLevelsUseCase = DefaultObserveAudioLevelsUseCase(
                audioLevelSource: audioLevelSource,
                timeProvider: timeProvider
            )
            sendPlaybackCommandUseCase = DefaultSendPlaybackCommandUseCase(nowPlayingSource: nowPlayingSource)
            openNowPlayingAppUseCase = DefaultOpenNowPlayingAppUseCase(appActivator: appActivator)
            let musicPreferencesRepository = UserDefaultsMusicPreferencesRepository(defaults: userDefaults)
            observeMusicPreferencesUseCase = DefaultObserveMusicPreferencesUseCase(
                musicPreferencesRepository: musicPreferencesRepository
            )
            updateMusicPreferencesUseCase = DefaultUpdateMusicPreferencesUseCase(
                musicPreferencesRepository: musicPreferencesRepository
            )
            observeAudioOutputUseCase = DefaultObserveAudioOutputUseCase(audioOutputSource: audioOutputSource)
            setOutputVolumeUseCase = DefaultSetOutputVolumeUseCase(audioOutputSource: audioOutputSource)
            selectOutputDeviceUseCase = DefaultSelectOutputDeviceUseCase(audioOutputSource: audioOutputSource)
            observeMediaKeysUseCase = DefaultObserveMediaKeysUseCase(mediaKeySource: mediaKeySource)
            observeMediaKeyAccessUseCase = DefaultObserveMediaKeyAccessUseCase(mediaKeySource: mediaKeySource)
            requestMediaKeyAccessUseCase = DefaultRequestMediaKeyAccessUseCase(mediaKeySource: mediaKeySource)
        }
    }
}
