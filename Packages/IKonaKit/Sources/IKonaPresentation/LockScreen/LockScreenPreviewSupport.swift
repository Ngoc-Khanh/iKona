import IKonaApplication
import IKonaDomain

#if DEBUG
@MainActor
enum LockScreenPreviewSupport {
    static func viewModel(state: LockIndicatorState) -> LockScreenViewModel {
        let viewModel = LockScreenViewModel(observeScreenLockUseCase: PreviewObserveScreenLockUseCase(state: state))
        Task { await viewModel.observe() }
        return viewModel
    }

    static func settingsViewModel() -> LockScreenSettingsViewModel {
        LockScreenSettingsViewModel(
            observeLockScreenPreferencesUseCase: PreviewObservePreferencesUseCase(),
            updateLockScreenPreferencesUseCase: PreviewUpdatePreferencesUseCase()
        )
    }
}

private struct PreviewObserveScreenLockUseCase: ObserveScreenLockUseCase {
    let state: LockIndicatorState

    func execute(_ command: Void) async throws -> ObserveScreenLockResult {
        ObserveScreenLockResult(states: AsyncStream { $0.yield(state); $0.finish() })
    }
}

private struct PreviewObservePreferencesUseCase: ObserveLockScreenPreferencesUseCase {
    func execute(_ command: Void) async throws -> ObserveLockScreenPreferencesResult {
        ObserveLockScreenPreferencesResult(preferences: AsyncStream { $0.yield(.default); $0.finish() })
    }
}

private struct PreviewUpdatePreferencesUseCase: UpdateLockScreenPreferencesUseCase {
    func execute(_ command: UpdateLockScreenPreferencesCommand) async throws {}
}
#endif
