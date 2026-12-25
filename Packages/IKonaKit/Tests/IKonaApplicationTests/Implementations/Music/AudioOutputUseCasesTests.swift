import IKonaApplication
import IKonaDomain
import Testing

@Suite("Audio output use cases")
struct AudioOutputUseCasesTests {
    private let source = FakeAudioOutputSource(AudioOutputFixtures.output)

    @Test("observe streams the current output, then each change")
    func observe() async throws {
        let result = try await DefaultObserveAudioOutputUseCase(audioOutputSource: source).execute()
        var outputs = result.output.makeAsyncIterator()
        #expect(await outputs.next() == AudioOutputFixtures.output)

        try await source.selectDevice(id: AudioOutputFixtures.headphones.id)

        #expect(await outputs.next()?.currentDeviceID == AudioOutputFixtures.headphones.id)
    }

    @Test("set volume applies a volume within range", arguments: [0.0, 0.25, 1.0])
    func setVolume(volume: Double) async throws {
        try await DefaultSetOutputVolumeUseCase(audioOutputSource: source)
            .execute(SetOutputVolumeCommand(volume: volume))

        #expect(await source.output.volume == volume)
    }

    @Test("set volume rejects a volume outside zero to one", arguments: [-0.1, 1.5, .nan])
    func rejectsOutOfRange(volume: Double) async {
        await #expect(throws: AudioOutputError.volumeOutOfRange) {
            try await DefaultSetOutputVolumeUseCase(audioOutputSource: source)
                .execute(SetOutputVolumeCommand(volume: volume))
        }
        #expect(await source.output.volume == 0.5)
    }

    @Test("set volume surfaces the source's error")
    func setVolumeFails() async {
        await source.fail(with: .volumeUnavailable)
        await #expect(throws: AudioOutputError.volumeUnavailable) {
            try await DefaultSetOutputVolumeUseCase(audioOutputSource: source)
                .execute(SetOutputVolumeCommand(volume: 0.3))
        }
    }

    @Test("select device switches the system output")
    func selectDevice() async throws {
        try await DefaultSelectOutputDeviceUseCase(audioOutputSource: source)
            .execute(SelectOutputDeviceCommand(deviceID: AudioOutputFixtures.headphones.id))

        #expect(await source.output.currentDeviceID == AudioOutputFixtures.headphones.id)
    }

    @Test("selecting a device that is gone surfaces deviceNotFound")
    func selectMissingDevice() async {
        await #expect(throws: AudioOutputError.deviceNotFound(id: "gone")) {
            try await DefaultSelectOutputDeviceUseCase(audioOutputSource: source)
                .execute(SelectOutputDeviceCommand(deviceID: "gone"))
        }
    }
}
