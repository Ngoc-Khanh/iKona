import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("IslandSettingsViewModel")
struct IslandSettingsViewModelTests {
    private let observeUseCase = StubObserveIslandPreferencesUseCase()
    private let updateUseCase = SpyUpdateIslandPreferencesUseCase()

    private func makeViewModel(
        availableAppearances: [IslandAppearance] = [.default, .clear, .glass]
    ) -> IslandSettingsViewModel {
        IslandSettingsViewModel(
            observeIslandPreferencesUseCase: observeUseCase,
            updateIslandPreferencesUseCase: updateUseCase,
            observeConnectedDisplaysUseCase: StubObserveConnectedDisplaysUseCase(),
            availableAppearances: availableAppearances
        )
    }

    private func makeLoadedViewModel() async throws -> IslandSettingsViewModel {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUseCase.send(.default)
        try #require(await eventually { viewModel.isLoaded })
        return viewModel
    }

    @Test("the appearance picker shows only with more than one choice")
    func appearancePicker() {
        let free = makeViewModel(availableAppearances: [.default])
        #expect(!free.showsAppearancePicker)
        let pro = makeViewModel(availableAppearances: [.default, .clear, .glass])
        #expect(pro.showsAppearancePicker)
        #expect(pro.availableAppearances == [.default, .clear, .glass])
    }

    @Test("starts from the defaults and shows the delay in seconds")
    func defaults() {
        let viewModel = makeViewModel()
        #expect(viewModel.preferences == .default)
        #expect(!viewModel.isLoaded)
        #expect(abs(viewModel.hoverDelaySeconds - 1) < 0.000_1)
        #expect(IslandSettingsViewModel.hoverDelaySecondsRange == 1.0 ... 5.0)
    }

    @Test("observe follows the stored preferences")
    func observe() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        let stored = IslandPreferences(display: .mainDisplay, expandsOnHover: false, hoverDelay: .milliseconds(2_500), playsHapticFeedback: true)

        observeUseCase.send(stored)

        #expect(await eventually { viewModel.preferences == stored })
    }

    @Test("ignores edits before the first snapshot")
    func ignoresEarlyEdits() async {
        let viewModel = makeViewModel()
        await viewModel.setDisplay(.mainDisplay)
        #expect(await updateUseCase.updates.isEmpty)
        #expect(viewModel.preferences == .default)
    }

    @Test("a failed edit restores the last observed preferences")
    func failedEditRestoresSnapshot() async throws {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        let stored = IslandPreferences(display: .automatic, expandsOnHover: false, hoverDelay: .milliseconds(2_500), playsHapticFeedback: true)
        observeUseCase.send(stored)
        try #require(await eventually { viewModel.preferences == stored })
        await updateUseCase.failUpdates()

        await viewModel.setDisplay(.mainDisplay)

        #expect(await updateUseCase.updates.last?.display == .mainDisplay)
        #expect(viewModel.preferences == stored)
    }

    @Test("a successful save returning after a newer snapshot does not change the rollback value")
    func lateSaveCompletionPreservesSnapshot() async throws {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUseCase.send(.default)
        try #require(await eventually { viewModel.isLoaded })

        let newer = IslandPreferences(display: .mainDisplay, expandsOnHover: false, hoverDelay: .milliseconds(2_500), playsHapticFeedback: true)
        await updateUseCase.beforeReturningSuccess { @MainActor in
            observeUseCase.send(newer)
            try #require(await eventually { viewModel.preferences == newer })
        }
        await viewModel.setDisplay(.mainDisplay)
        await updateUseCase.failUpdates()
        await viewModel.setExpandsOnHover(true)

        #expect(viewModel.preferences == newer)
    }

    @Test("changing the display keeps the other preferences")
    func setDisplay() async throws {
        let viewModel = try await makeLoadedViewModel()
        await viewModel.setDisplay(.mainDisplay)

        var expected = IslandPreferences.default
        expected.display = .mainDisplay
        #expect(viewModel.preferences == expected)
        #expect(await updateUseCase.updates == [expected])
    }

    @Test("turning hover expansion off is saved")
    func setExpandsOnHover() async throws {
        let viewModel = try await makeLoadedViewModel()
        await viewModel.setExpandsOnHover(false)
        #expect(await updateUseCase.updates.last?.expandsOnHover == false)
    }

    @Test("turning haptic feedback off is saved")
    func setPlaysHapticFeedback() async throws {
        let viewModel = try await makeLoadedViewModel()
        await viewModel.setPlaysHapticFeedback(false)
        #expect(await updateUseCase.updates.last?.playsHapticFeedback == false)
        #expect(viewModel.preferences.playsHapticFeedback == false)
    }

    @Test("appearance saves without changing other Island preferences", arguments: [IslandAppearance.clear, .glass, .default])
    func setAppearance(_ appearance: IslandAppearance) async throws {
        let viewModel = try await makeLoadedViewModel()
        var expected = IslandPreferences.default
        expected.appearance = appearance

        await viewModel.setAppearance(appearance)

        #expect(viewModel.preferences == expected)
        #expect(await updateUseCase.updates == [expected])
    }

    @Test("a failed appearance change restores the saved appearance")
    func failedAppearanceChange() async throws {
        let viewModel = try await makeLoadedViewModel()
        await updateUseCase.failUpdates()

        await viewModel.setAppearance(.glass)

        #expect(await updateUseCase.updates.last?.appearance == .glass)
        #expect(viewModel.preferences.appearance == .default)
    }

    @Test("dragging previews the delay but only the final step is saved")
    func dragDelay() async throws {
        let viewModel = try await makeLoadedViewModel()
        viewModel.previewHoverDelay(seconds: 2)
        viewModel.previewHoverDelay(seconds: 2.5)
        #expect(viewModel.hoverDelaySeconds == 2.5)
        #expect(await updateUseCase.updates.isEmpty)
        #expect(viewModel.preferences == .default)
        await viewModel.commitHoverDelay()
        #expect(await updateUseCase.updates.map(\.hoverDelay) == [.milliseconds(2_500)])
    }

    @Test("the hover delay snaps to 0.5 s steps inside the range", arguments: [
        (2.3, Duration.milliseconds(2_500)),
        (3.2, Duration.seconds(3)),
        (0.0, Duration.seconds(1)),
        (9.0, Duration.seconds(5)),
    ])
    func setHoverDelay(seconds: Double, expected: Duration) async throws {
        let viewModel = try await makeLoadedViewModel()
        await viewModel.setHoverDelay(seconds: seconds)
        #expect(viewModel.preferences.hoverDelay == expected)
        #expect(await updateUseCase.updates.last?.hoverDelay == expected)
    }
}
