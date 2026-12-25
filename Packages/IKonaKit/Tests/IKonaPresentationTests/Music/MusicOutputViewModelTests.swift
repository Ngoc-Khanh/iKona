import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicOutputViewModel")
struct MusicOutputViewModelTests {
    private static let speakers = AudioOutputDevice(id: "speakers", name: "Speakers", transport: .builtIn)
    private static let headphones = AudioOutputDevice(id: "headphones", name: "Headphones", transport: .bluetooth)
    private static let output = AudioOutput(
        devices: [speakers, headphones],
        currentDeviceID: speakers.id,
        volume: 0.4,
        isMuted: false
    )

    private let observeUseCase = StubObserveAudioOutputUseCase()
    private let setVolumeUseCase = SpySetOutputVolumeUseCase()
    private let selectDeviceUseCase = SpySelectOutputDeviceUseCase()
    private let viewModel: MusicOutputViewModel

    init() {
        viewModel = MusicOutputViewModel(
            observeAudioOutputUseCase: observeUseCase,
            setOutputVolumeUseCase: setVolumeUseCase,
            selectOutputDeviceUseCase: selectDeviceUseCase
        )
    }

    private func show(_ output: AudioOutput) async -> Task<Void, Never> {
        let task = Task { await viewModel.observe() }
        observeUseCase.send(output)
        _ = await eventually { viewModel.output == output }
        return task
    }

    @Test("observing publishes the devices, the current one and its volume")
    func observe() async {
        #expect(viewModel.output == nil)
        #expect(viewModel.volume == nil)
        let task = await show(Self.output)
        #expect(viewModel.devices == [Self.speakers, Self.headphones])
        #expect(viewModel.currentDevice == Self.speakers)
        #expect(viewModel.volume == 0.4)
        task.cancel()
    }

    @Test("a muted device shows zero volume")
    func muted() async {
        let task = await show(AudioOutput(devices: [Self.speakers], currentDeviceID: Self.speakers.id, volume: 0.4, isMuted: true))
        #expect(viewModel.volume == 0)
        task.cancel()
    }

    @Test("setting the volume shows it at once and sends it clamped", arguments: [(0.7, 0.7), (-1, 0), (3, 1)])
    func setVolume(requested: Double, applied: Double) async {
        let task = await show(Self.output)
        await viewModel.setVolume(requested)
        #expect(setVolumeUseCase.volumes == [applied])
        #expect(viewModel.volume == applied)
        task.cancel()
    }

    @Test("a refused volume falls back to the reported one")
    func volumeFailure() async {
        setVolumeUseCase.failAll()
        let task = await show(Self.output)
        await viewModel.setVolume(0.9)
        #expect(viewModel.volume == 0.4)
        task.cancel()
    }

    @Test("a device without volume control ignores volume changes")
    func noVolumeControl() async {
        let task = await show(AudioOutput(devices: [Self.speakers], currentDeviceID: Self.speakers.id, volume: nil, isMuted: false))
        await viewModel.setVolume(0.5)
        #expect(setVolumeUseCase.volumes.isEmpty)
        task.cancel()
    }

    @Test("choosing a device selects it unless it is already current")
    func selectDevice() async {
        let task = await show(Self.output)
        await viewModel.select(Self.speakers)
        await viewModel.select(Self.headphones)
        #expect(selectDeviceUseCase.deviceIDs == [Self.headphones.id])
        task.cancel()
    }
}
