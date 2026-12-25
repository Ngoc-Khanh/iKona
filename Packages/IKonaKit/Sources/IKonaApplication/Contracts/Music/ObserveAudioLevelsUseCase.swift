import IKonaDomain

public struct ObserveAudioLevelsCommand: Sendable, Equatable {
    /// The app that is playing.
    public let bundleID: String

    public init(bundleID: String) {
        self.bundleID = bundleID
    }
}

public struct ObserveAudioLevelsResult: Sendable {
    /// The levels to show, or `nil` to play the usual loop again. Nothing is sent before the first signal.
    public let levels: AsyncStream<AudioLevels?>

    public init(levels: AsyncStream<AudioLevels?>) {
        self.levels = levels
    }
}

/// Streams the levels of the playing app while the stream is read.
public protocol ObserveAudioLevelsUseCase: UseCase<ObserveAudioLevelsCommand, ObserveAudioLevelsResult> {}
