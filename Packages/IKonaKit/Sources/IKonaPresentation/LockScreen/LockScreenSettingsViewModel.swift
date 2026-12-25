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

    /// What the Settings sidebar says about the feature.
    public var settingsStatus: SettingsPaneStatus? {
        SettingsPaneStatus(isLoaded: isLoaded, isEnabled: preferences.isEnabled)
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

    public func setEnabled(_ value: Bool) async { await update(\.isEnabled, value) }
    public func setPlaysSounds(_ value: Bool) async { await update(\.playsSounds, value) }

    private func update(_ keyPath: WritableKeyPath<LockScreenPreferences, Bool>, _ value: Bool) async {
        guard isLoaded else { return }
        var next = preferences
        next[keyPath: keyPath] = value
        preferences = next
        do {
            try await updateLockScreenPreferencesUseCase.execute(UpdateLockScreenPreferencesCommand(preferences: next))
        } catch {
            preferences = confirmed
        }
    }
}
