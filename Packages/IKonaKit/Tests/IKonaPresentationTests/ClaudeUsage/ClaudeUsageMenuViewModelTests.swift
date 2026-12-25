import IKonaDomain
import IKonaPresentation
import Testing
import IKonaPresentationTestSupport

@MainActor
@Suite("ClaudeUsageMenuViewModel")
struct ClaudeUsageMenuViewModelTests {
    @Test("the Claude item follows the preference and shows the usage")
    func claudeUsage() async {
        let preferences = StubObserveClaudeUsagePreferencesUseCase()
        let show = SpyShowClaudeUsageUseCase()
        let viewModel = ClaudeUsageMenuViewModel(
            observeClaudeUsagePreferencesUseCase: preferences,
            showClaudeUsageUseCase: show
        )
        #expect(!viewModel.isEnabled)
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        preferences.send(ClaudeUsagePreferences(isEnabled: true))
        #expect(await eventually { viewModel.isEnabled })

        await viewModel.showClaudeUsage()
        #expect(await show.callCount == 1)
    }

    @Test("the Claude Usage action becomes unavailable when preference observation ends")
    func claudeUsageObservationEnds() async {
        let preferences = StubObserveClaudeUsagePreferencesUseCase()
        let viewModel = ClaudeUsageMenuViewModel(
            observeClaudeUsagePreferencesUseCase: preferences,
            showClaudeUsageUseCase: SpyShowClaudeUsageUseCase()
        )
        preferences.send(ClaudeUsagePreferences(isEnabled: true))
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }
        #expect(await eventually { viewModel.isEnabled })

        preferences.finish()
        await task.value
        #expect(!viewModel.isEnabled)
    }

    @Test("the Claude Usage action does nothing while the widget is off")
    func claudeUsageWhileDisabled() async throws {
        let preferences = StubObserveClaudeUsagePreferencesUseCase()
        let show = SpyShowClaudeUsageUseCase()
        let viewModel = ClaudeUsageMenuViewModel(
            observeClaudeUsagePreferencesUseCase: preferences,
            showClaudeUsageUseCase: show
        )
        let task = Task { await viewModel.observe() }
        defer { task.cancel() }

        preferences.send(ClaudeUsagePreferences(isEnabled: true))
        try #require(await eventually { viewModel.isEnabled })
        preferences.send(ClaudeUsagePreferences(isEnabled: false))
        try #require(await eventually { !viewModel.isEnabled })

        await viewModel.showClaudeUsage()
        #expect(await show.callCount == 0)
    }
}
