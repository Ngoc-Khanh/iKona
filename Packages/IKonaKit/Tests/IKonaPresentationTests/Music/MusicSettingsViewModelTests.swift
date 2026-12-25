import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("MusicSettingsViewModel")
struct MusicSettingsViewModelTests {
    private let observeUseCase = StubObserveMusicPreferencesUseCase()
    private let updateUseCase = SpyUpdateMusicPreferencesUseCase()
    private let accessUseCase = StubObserveMediaKeyAccessUseCase()
    private let requestAccessUseCase = SpyRequestMediaKeyAccessUseCase()

    private func makeViewModel() -> MusicSettingsViewModel {
        MusicSettingsViewModel(
            observeMusicPreferencesUseCase: observeUseCase,
            updateMusicPreferencesUseCase: updateUseCase,
            observeMediaKeyAccessUseCase: accessUseCase,
            requestMediaKeyAccessUseCase: requestAccessUseCase
        )
    }

    private func makeLoadedViewModel() async throws -> MusicSettingsViewModel {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUseCase.send(.default)
        try #require(await eventually { viewModel.isLoaded })
        return viewModel
    }

    @Test("starts from the defaults, not loaded")
    func defaults() {
        let viewModel = makeViewModel()
        #expect(viewModel.preferences == .default)
        #expect(!viewModel.isLoaded)
    }

    @Test("observe follows the stored preferences")
    func observe() async {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUseCase.send(MusicPreferences(accessory: .none))
        #expect(await eventually { viewModel.preferences == MusicPreferences(accessory: .none) })
    }

    @Test("only none and shuffle are offered; a stored repeat shows as none")
    func offeredAccessories() async {
        #expect(MusicSettingsViewModel.accessories == [.none, .shuffle])
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUseCase.send(MusicPreferences(accessory: .repeat))
        #expect(await eventually { viewModel.preferences.accessory == .repeat })
        #expect(viewModel.selectedAccessory == .none)
    }

    @Test("ignores edits before the first snapshot")
    func ignoresEarlyEdits() async {
        await makeViewModel().setAccessory(.repeat)
        #expect(await updateUseCase.updates.isEmpty)
    }

    @Test("turning on following the sound saves it")
    func setFollowsAudio() async throws {
        let viewModel = try await makeLoadedViewModel()
        await viewModel.setFollowsAudio(true)
        #expect(viewModel.preferences.followsAudio)
        #expect(await updateUseCase.updates.map(\.followsAudio) == [true])
    }

    @Test("choosing an accessory saves it and shows it at once")
    func setAccessory() async throws {
        let viewModel = try await makeLoadedViewModel()
        await viewModel.setAccessory(.repeat)
        #expect(viewModel.preferences == MusicPreferences(accessory: .repeat))
        #expect(await updateUseCase.updates == [MusicPreferences(accessory: .repeat)])
    }

    @Test("quick peek options save at once, and the duration stays in the offered range")
    func setQuickPeek() async throws {
        let viewModel = try await makeLoadedViewModel()

        await viewModel.setQuickPeekEnabled(false)
        await viewModel.setQuickPeekShowsOnTrackChange(false)
        await viewModel.setQuickPeekDuration(seconds: 9)

        let expected = MusicQuickPeek(isEnabled: false, showsOnTrackChange: false, duration: .seconds(5))
        #expect(viewModel.preferences.quickPeek == expected)
        #expect(await updateUseCase.updates.last?.quickPeek == expected)
        await viewModel.setQuickPeekDuration(seconds: 0)
        #expect(viewModel.preferences.quickPeek.duration == .seconds(1))
        #expect(viewModel.quickPeekSeconds == 1)
    }

    @Test("choosing a media key style saves it without changing other preferences")
    func setMediaKeyStyle() async throws {
        let startingPreferences = MusicPreferences(
            accessory: .repeat,
            quickPeek: MusicQuickPeek(isEnabled: false, showsOnTrackChange: false, duration: .seconds(4)),
            showsMediaKeys: false
        )
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUseCase.send(startingPreferences)
        try #require(await eventually { viewModel.isLoaded })

        await viewModel.setMediaKeyStyle(.droplet)

        #expect(viewModel.preferences.mediaKeyStyle == .droplet)
        #expect(viewModel.preferences.accessory == .repeat)
        #expect(viewModel.preferences.quickPeek == startingPreferences.quickPeek)
        #expect(!viewModel.preferences.showsMediaKeys)
        #expect(await updateUseCase.updates.last?.mediaKeyStyle == .droplet)
        #expect(await updateUseCase.updates.last?.showsMediaKeys == false)
    }

    @Test("showing media keys can be turned off and is saved at once")
    func setShowsMediaKeys() async throws {
        let viewModel = try await makeLoadedViewModel()

        await viewModel.setShowsMediaKeys(false)

        #expect(!viewModel.preferences.showsMediaKeys)
        #expect(await updateUseCase.updates.last?.showsMediaKeys == false)
    }

    @Test("media key access is unknown until the system answers, then follows it")
    func observesAccess() async {
        let viewModel = makeViewModel()
        #expect(viewModel.isMediaKeyAccessGranted == nil)
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        accessUseCase.send(false)
        #expect(await eventually { viewModel.isMediaKeyAccessGranted == false })
        accessUseCase.send(true)
        #expect(await eventually { viewModel.isMediaKeyAccessGranted == true })
    }

    @Test("asking for media key access goes to the system")
    func requestsAccess() async {
        await makeViewModel().requestMediaKeyAccess()
        #expect(await requestAccessUseCase.requestCount == 1)
    }

    @Test("a failed save restores the stored accessory")
    func failure() async throws {
        await updateUseCase.failUpdates()
        let viewModel = try await makeLoadedViewModel()
        await viewModel.setAccessory(.none)
        #expect(viewModel.preferences == .default)
    }

    @Test("access is missed only while the media keys are shown")
    func needsMediaKeyAccess() async throws {
        let viewModel = makeViewModel()
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUseCase.send(.default)
        #expect(await eventually { viewModel.isLoaded })
        #expect(viewModel.settingsStatus == nil, "unknown until macOS answers")
        accessUseCase.send(false)
        #expect(await eventually { viewModel.settingsStatus == .needsAccess })
        await viewModel.setShowsMediaKeys(false)
        #expect(viewModel.settingsStatus == nil)
        await viewModel.setShowsMediaKeys(true)
        accessUseCase.send(true)
        #expect(await eventually { viewModel.settingsStatus == nil })
    }
}
