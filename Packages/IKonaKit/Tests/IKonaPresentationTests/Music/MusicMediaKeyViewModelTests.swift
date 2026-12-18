import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicMediaKeyViewModel")
struct MusicMediaKeyViewModelTests {
    private let mediaKeysUseCase = StubObserveMediaKeysUseCase()
    private let preferencesUseCase = StubObserveMusicPreferencesUseCase()
    private let viewModel: MusicMediaKeyViewModel

    init() {
        viewModel = MusicMediaKeyViewModel(
            observeMediaKeysUseCase: mediaKeysUseCase,
            observeMusicPreferencesUseCase: preferencesUseCase
        )
    }

    private func observe(
        showsMediaKeys: Bool = true, style: MusicMediaKeyStyle = .classic
    ) async -> Task<Void, Never> {
        let task = Task { await viewModel.observe() }
        preferencesUseCase.send(MusicPreferences(accessory: .shuffle, showsMediaKeys: showsMediaKeys, mediaKeyStyle: style))
        _ = await eventually { viewModel.showsMediaKeys == showsMediaKeys && viewModel.mediaKeyStyle == style }
        return task
    }

    private func press(_ key: MediaKey) async throws -> MusicMediaKeyFeedback {
        mediaKeysUseCase.press(key)
        _ = await eventually { viewModel.feedback?.key == key }
        return try #require(viewModel.feedback)
    }

    @Test("nothing shows before a key is pressed")
    func initialState() {
        #expect(viewModel.feedback == nil)
    }

    @Test("a pressed key shows on its side", arguments: MediaKey.allCases)
    func showsKey(key: MediaKey) async {
        let task = await observe()
        defer { task.cancel() }

        mediaKeysUseCase.press(key)

        #expect(await eventually { viewModel.feedback?.key == key })
    }

    @Test("another press replaces the shown key and outlives the first one's end")
    func replaces() async throws {
        let task = await observe()
        defer { task.cancel() }
        mediaKeysUseCase.press(.previousTrack)
        _ = await eventually { viewModel.feedback != nil }
        let first = try #require(viewModel.feedback)

        mediaKeysUseCase.press(.nextTrack)
        _ = await eventually { viewModel.feedback?.key == .nextTrack }
        viewModel.endFeedback(id: first.id)

        #expect(viewModel.feedback?.key == .nextTrack)
        #expect(viewModel.feedback?.id != first.id)
    }

    @Test("ending the shown key hides it")
    func ends() async throws {
        let task = await observe()
        defer { task.cancel() }
        mediaKeysUseCase.press(.nextTrack)
        _ = await eventually { viewModel.feedback != nil }

        viewModel.endFeedback(id: try #require(viewModel.feedback).id)

        #expect(viewModel.feedback == nil)
    }

    @Test("keys are ignored while Settings turns them off")
    func turnedOff() async {
        let task = await observe(showsMediaKeys: false)
        defer { task.cancel() }

        mediaKeysUseCase.press(.nextTrack)

        #expect(await !eventually(timeout: .milliseconds(100)) { viewModel.feedback != nil })
    }

    @Test("turning keys off hides the shown key")
    func turningOffHides() async {
        let task = await observe()
        defer { task.cancel() }
        mediaKeysUseCase.press(.previousTrack)
        _ = await eventually { viewModel.feedback != nil }

        preferencesUseCase.send(MusicPreferences(accessory: .shuffle, showsMediaKeys: false))

        #expect(await eventually { viewModel.feedback == nil })
    }

    @Test("Classic offers its press to open the peek; Droplet does not")
    func classicPress() async throws {
        let task = await observe()
        defer { task.cancel() }
        let feedback = try await press(.nextTrack)
        #expect(viewModel.classicFeedback == feedback)

        preferencesUseCase.send(MusicPreferences(accessory: .shuffle, mediaKeyStyle: .droplet))
        _ = await eventually { viewModel.mediaKeyStyle == .droplet }

        #expect(viewModel.classicFeedback == nil)
    }

    @Test("Classic feedback held open by the peek outlasts its time and ends with the peek")
    func classicHeldOpen() async throws {
        let task = await observe()
        defer { task.cancel() }
        let feedback = try await press(.nextTrack)

        viewModel.holdFeedbackOpen(true)
        viewModel.endFeedback(id: feedback.id)
        #expect(viewModel.feedback == feedback)

        viewModel.holdFeedbackOpen(false)
        #expect(viewModel.feedback == nil)
    }

    @Test("Classic feedback ends with the peek even before its own time is up")
    func classicEndsWithPeek() async throws {
        let task = await observe()
        defer { task.cancel() }
        viewModel.holdFeedbackOpen(true)
        _ = try await press(.previousTrack)

        viewModel.holdFeedbackOpen(false)

        #expect(viewModel.feedback == nil)
    }

    @Test("Droplet keeps its own time while the peek is open")
    func dropletIgnoresHold() async throws {
        let task = await observe(style: .droplet)
        defer { task.cancel() }
        let feedback = try await press(.nextTrack)

        viewModel.holdFeedbackOpen(true)
        viewModel.endFeedback(id: feedback.id)
        #expect(viewModel.feedback == nil)

        let next = try await press(.nextTrack)
        viewModel.holdFeedbackOpen(false)
        #expect(viewModel.feedback == next)
    }

    @Test("changing the style ends a press the peek was holding past its time")
    func styleChangeEndsHeldPress() async throws {
        let task = await observe()
        defer { task.cancel() }
        let feedback = try await press(.nextTrack)
        viewModel.holdFeedbackOpen(true)
        viewModel.endFeedback(id: feedback.id)

        preferencesUseCase.send(MusicPreferences(accessory: .shuffle, mediaKeyStyle: .droplet))

        #expect(await eventually { viewModel.feedback == nil })
    }
}
