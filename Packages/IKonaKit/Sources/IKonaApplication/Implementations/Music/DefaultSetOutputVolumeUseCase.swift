import IKonaDomain

public struct DefaultSetOutputVolumeUseCase: SetOutputVolumeUseCase {
    private let audioOutputSource: any AudioOutputSource

    public init(audioOutputSource: any AudioOutputSource) {
        self.audioOutputSource = audioOutputSource
    }

    public func execute(_ command: SetOutputVolumeCommand) async throws {
        guard AudioOutput.volumeRange.contains(command.volume) else { throw AudioOutputError.volumeOutOfRange }
        try await audioOutputSource.setVolume(command.volume)
    }
}
