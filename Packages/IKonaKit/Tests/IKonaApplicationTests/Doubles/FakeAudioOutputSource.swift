import IKonaDomain

/// An in-memory output: `outputChanges()` yields the current output, then every change. Volume and
/// device changes apply to it like the system would.
actor FakeAudioOutputSource: AudioOutputSource {
    private(set) var output: AudioOutput
    private var continuations: [AsyncStream<AudioOutput>.Continuation] = []
    private var failure: AudioOutputError?

    init(_ output: AudioOutput) {
        self.output = output
    }

    func outputChanges() -> AsyncStream<AudioOutput> {
        let (stream, continuation) = AsyncStream.makeStream(of: AudioOutput.self)
        continuations.append(continuation)
        continuation.yield(output)
        return stream
    }

    func setVolume(_ volume: Double) throws {
        if let failure { throw failure }
        publish(AudioOutput(
            devices: output.devices,
            currentDeviceID: output.currentDeviceID,
            volume: volume,
            isMuted: output.isMuted && volume == 0
        ))
    }

    func selectDevice(id deviceID: String) throws {
        if let failure { throw failure }
        guard output.devices.contains(where: { $0.id == deviceID }) else {
            throw AudioOutputError.deviceNotFound(id: deviceID)
        }
        publish(AudioOutput(devices: output.devices, currentDeviceID: deviceID, volume: output.volume, isMuted: false))
    }

    func fail(with error: AudioOutputError) {
        failure = error
    }

    func publish(_ output: AudioOutput) {
        self.output = output
        continuations.forEach { $0.yield(output) }
    }
}

/// Values shared by the audio output tests.
enum AudioOutputFixtures {
    static let speakers = AudioOutputDevice(id: "speakers", name: "Speakers", transport: .builtIn)
    static let headphones = AudioOutputDevice(id: "headphones", name: "Headphones", transport: .bluetooth)
    static let output = AudioOutput(
        devices: [speakers, headphones],
        currentDeviceID: speakers.id,
        volume: 0.5,
        isMuted: false
    )
}
