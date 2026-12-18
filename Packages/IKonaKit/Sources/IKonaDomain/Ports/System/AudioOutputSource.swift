/// The system's sound output devices and volume. Implemented in IKonaInfrastructure.
public protocol AudioOutputSource: Sendable {
    /// The current output first, then one element per change. Each call returns a new stream.
    func outputChanges() async -> AsyncStream<AudioOutput>

    /// Sets the current device's volume, unmuting it when `volume` is above zero. Throws `AudioOutputError`.
    func setVolume(_ volume: Double) async throws

    /// Makes the device with `deviceID` the system's output. Throws `AudioOutputError`.
    func selectDevice(id deviceID: String) async throws
}
