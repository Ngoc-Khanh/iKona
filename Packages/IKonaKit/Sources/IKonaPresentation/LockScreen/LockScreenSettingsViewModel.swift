import IKonaApplication
import IKonaDomain
import Observation

@Observable
public final class LockScreenSettingsViewModel {
    public private(set) var preferences = LockScreenPreferences.default
    public private(set) var isLoaded = false

    private var confirmed = LockScreenPreferences.default
    private let observeLockScreenPreferencesUseCase: any ObserveLockScreenPreferencesUseCase
    private let updateLockScreenPreferencesUseCase: any UpdateLockScreenPreferencesUseCase

    public init(
        observeLockScreenPreferencesUseCase: any ObserveLockScreenPreferencesUseCase,
        updateLockScreenPreferencesUseCase: any UpdateLockScreenPreferencesUseCase
    ) {
        self.observeLockScreenPreferencesUseCase = observeLockScreenPreferencesUseCase
        self.updateLockScreenPreferencesUseCase = updateLockScreenPreferencesUseCase
    }

    public func observe() async {
        do {
            for await value in try await observeLockScreenPreferencesUseCase.execute().preferences {
                confirmed = value
                preferences = value
                isLoaded = true
            }
        } catch {
            // The stream only ends on cancellation; the pane keeps the last preferences.
        }
    }

    public func setEnabled(_ isEnabled: Bool) async {
        guard isLoaded else { return }
        var value = preferences
        value.isEnabled = isEnabled
        preferences = value
        do {
            try await updateLockScreenPreferencesUseCase.execute(UpdateLockScreenPreferencesCommand(preferences: value))
        } catch {
            preferences = confirmed
        }
    }
}
