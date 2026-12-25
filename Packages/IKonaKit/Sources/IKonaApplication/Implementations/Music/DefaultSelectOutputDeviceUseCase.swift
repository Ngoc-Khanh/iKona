import IKonaDomain

public struct DefaultSelectOutputDeviceUseCase: SelectOutputDeviceUseCase {
    private let audioOutputSource: any AudioOutputSource

    public init(audioOutputSource: any AudioOutputSource) {
        self.audioOutputSource = audioOutputSource
    }

    public func execute(_ command: SelectOutputDeviceCommand) async throws {
        try await audioOutputSource.selectDevice(id: command.deviceID)
    }
}
