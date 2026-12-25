import IKonaApplication
import IKonaDomain

/// The waveform that follows the sound.
extension MusicViewModel {
    /// The app whose sound the waveform follows, or `nil` when it plays its own loop.
    var audioLevelsBundleID: String? {
        followsAudio && isPlaying ? nowPlaying?.sourceBundleID : nil
    }

    /// Calls `show` with the app's levels, `nil` to go back to the loop, until the calling task is
    /// cancelled; the capture stops with it.
    func followAudioLevels(of bundleID: String, show: (AudioLevels?) -> Void) async {
        let command = ObserveAudioLevelsCommand(bundleID: bundleID)
        // The use case cannot fail; a source that cannot tap ends the stream and the loop stays.
        guard let result = try? await observeAudioLevelsUseCase.execute(command) else { return }
        for await levels in result.levels {
            show(levels)
        }
    }
}
