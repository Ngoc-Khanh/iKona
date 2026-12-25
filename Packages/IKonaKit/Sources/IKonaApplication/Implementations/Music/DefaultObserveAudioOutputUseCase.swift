import IKonaDomain

public struct DefaultObserveAudioOutputUseCase: ObserveAudioOutputUseCase {
    private let audioOutputSource: any AudioOutputSource

    public init(audioOutputSource: any AudioOutputSource) {
        self.audioOutputSource = audioOutputSource
    }

    public func execute(_ command: Void) async throws -> ObserveAudioOutputResult {
        ObserveAudioOutputResult(output: await audioOutputSource.outputChanges())
    }
}
