/// The system's sound output: the devices on offer, the one in use and its volume.
public struct AudioOutput: Sendable, Equatable {
    /// The volumes `volume` and `AudioOutputSource.setVolume(_:)` accept.
    public static let volumeRange: ClosedRange<Double> = 0 ... 1

    public let devices: [AudioOutputDevice]
    public let currentDeviceID: String?
    /// The current device's volume in `volumeRange`; `nil` when the device has no volume control.
    public let volume: Double?
    public let isMuted: Bool

    public init(devices: [AudioOutputDevice], currentDeviceID: String?, volume: Double?, isMuted: Bool) {
        self.devices = devices
        self.currentDeviceID = currentDeviceID
        self.volume = volume
        self.isMuted = isMuted
    }

    public var currentDevice: AudioOutputDevice? {
        devices.first { $0.id == currentDeviceID }
    }

    /// The volume as heard: zero while muted.
    public var audibleVolume: Double? {
        volume.map { isMuted ? 0 : $0 }
    }
}
