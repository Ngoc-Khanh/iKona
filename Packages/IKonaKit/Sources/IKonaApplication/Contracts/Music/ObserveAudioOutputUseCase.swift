import IKonaDomain

public struct ObserveAudioOutputResult: Sendable {
    /// The current output first, then every change.
    public let output: AsyncStream<AudioOutput>

    public init(output: AsyncStream<AudioOutput>) {
        self.output = output
    }
}

/// Streams the system's output devices and volume.
public protocol ObserveAudioOutputUseCase: UseCase<Void, ObserveAudioOutputResult> {}
