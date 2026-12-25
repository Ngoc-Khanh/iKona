import IKonaDomain
@testable import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("ClaudeUsageSettingsViewModel")
struct ClaudeUsageSettingsViewModelTests {
    private let observePreferences = StubObserveClaudeUsagePreferencesUseCase()
    private let observeUsage = StubObserveClaudeUsageUseCase()

    private func makeViewModel(
        update: SpyUpdateClaudeUsagePreferencesUseCase
    ) -> ClaudeUsageSettingsViewModel {
        ClaudeUsageSettingsViewModel(
            observeClaudeUsagePreferencesUseCase: observePreferences,
            updateClaudeUsagePreferencesUseCase: update,
            observeClaudeUsageUseCase: observeUsage
        )
    }

    @Test("enabling saves the preference")
    func enable() async {
        let update = SpyUpdateClaudeUsagePreferencesUseCase()
        let viewModel = makeViewModel(update: update)
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observePreferences.send(.default)
        #expect(await eventually { viewModel.isLoaded })

        await viewModel.setEnabled(true)

        #expect(viewModel.preferences.isEnabled)
        #expect(await update.saved == [ClaudeUsagePreferences(isEnabled: true)])
    }

    @Test("pinning saves the preference and keeps the feature on")
    func pin() async {
        let update = SpyUpdateClaudeUsagePreferencesUseCase()
        let viewModel = makeViewModel(update: update)
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observePreferences.send(ClaudeUsagePreferences(isEnabled: true))
        #expect(await eventually { viewModel.isLoaded })

        await viewModel.setPinned(true)

        #expect(viewModel.preferences.isPinned)
        #expect(await update.saved == [ClaudeUsagePreferences(isEnabled: true, isPinned: true)])
    }

    @Test("a failed save reverts")
    func revert() async {
        let viewModel = makeViewModel(update: SpyUpdateClaudeUsagePreferencesUseCase(fails: true))
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observePreferences.send(.default)
        #expect(await eventually { viewModel.isLoaded })

        await viewModel.setEnabled(true)

        #expect(!viewModel.preferences.isEnabled)
    }

    @Test("the last reading's error is explained while enabled")
    func errorMessage() async {
        let viewModel = makeViewModel(update: SpyUpdateClaudeUsagePreferencesUseCase())
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        observeUsage.send(ClaudeUsageSnapshot(error: .notSignedIn))
        observePreferences.send(ClaudeUsagePreferences(isEnabled: true))

        #expect(await eventually {
            viewModel.errorMessage == ClaudeUsageFormat.message(.notSignedIn)
        })

        observePreferences.send(.default)
        #expect(await eventually { viewModel.errorMessage == nil })
    }

    @Test("the sidebar says when the feature is off")
    func settingsStatus() async {
        let viewModel = makeViewModel(update: SpyUpdateClaudeUsagePreferencesUseCase())
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        #expect(viewModel.settingsStatus == nil)
        observePreferences.send(ClaudeUsagePreferences(isEnabled: false))
        #expect(await eventually { viewModel.settingsStatus == .off })
        observePreferences.send(ClaudeUsagePreferences(isEnabled: true))
        #expect(await eventually { viewModel.settingsStatus == nil })
    }
}
