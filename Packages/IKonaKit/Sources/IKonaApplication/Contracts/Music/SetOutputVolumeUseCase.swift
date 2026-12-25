import IKonaDomain

public struct SetOutputVolumeCommand: Sendable, Equatable {
    /// In `AudioOutput.volumeRange`.
    public let volume: Double

    public init(volume: Double) {
        self.volume = volume
    }
}

/// Sets the current output device's volume. Throws `AudioOutputError.volumeOutOfRange` for a volume
/// outside `AudioOutput.volumeRange`, and the source's `AudioOutputError` when the device refuses it.
public protocol SetOutputVolumeUseCase: UseCase<SetOutputVolumeCommand, Void> {}
