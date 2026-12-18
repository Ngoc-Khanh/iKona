import IKonaDomain

public struct SelectOutputDeviceCommand: Sendable, Equatable {
    public let deviceID: String

    public init(deviceID: String) {
        self.deviceID = deviceID
    }
}

/// Makes a device the system's sound output. Throws `AudioOutputError`.
public protocol SelectOutputDeviceUseCase: UseCase<SelectOutputDeviceCommand, Void> {}
