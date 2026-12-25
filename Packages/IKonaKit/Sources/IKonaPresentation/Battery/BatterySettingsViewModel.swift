import IKonaApplication
import IKonaDomain
import Observation

@Observable
public final class BatterySettingsViewModel {
    public private(set) var preferences = BatteryPreferences.default
    public private(set) var isLoaded = false

    private var confirmed = BatteryPreferences.default
    private let observeBatteryPreferencesUseCase: any ObserveBatteryPreferencesUseCase
    private let updateBatteryPreferencesUseCase: any UpdateBatteryPreferencesUseCase

    public init(
        observeBatteryPreferencesUseCase: any ObserveBatteryPreferencesUseCase,
        updateBatteryPreferencesUseCase: any UpdateBatteryPreferencesUseCase
    ) {
        self.observeBatteryPreferencesUseCase = observeBatteryPreferencesUseCase
        self.updateBatteryPreferencesUseCase = updateBatteryPreferencesUseCase
    }

    public var durationSeconds: Double {
        let components = preferences.displayDuration.components
        return Double(components.seconds) + Double(components.attoseconds) / 1e18
    }

    /// What the Settings sidebar says about the feature.
    public var settingsStatus: SettingsPaneStatus? {
        SettingsPaneStatus(isLoaded: isLoaded, isEnabled: preferences.isEnabled)
    }

    public func observe() async {
        do {
            for await value in try await observeBatteryPreferencesUseCase.execute().preferences {
                confirmed = value
                preferences = value
                isLoaded = true
            }
        } catch {}
    }

    public func setEnabled(_ value: Bool) async { await update(\.isEnabled, value) }
    public func setDuration(seconds: Double) async {
        guard seconds.isFinite else { return }
        let bounded = min(max(seconds, 0), 3_600)
        let duration = min(
            max(.milliseconds(Int64((bounded * 1_000).rounded())), BatteryPreferences.durationRange.lowerBound),
            BatteryPreferences.durationRange.upperBound
        )
        await update(\.displayDuration, duration)
    }
    public func setWarnsOnLowBattery(_ value: Bool) async { await update(\.warnsOnLowBattery, value) }
    public func setLowBatteryThreshold(_ value: Int) async { await update(\.lowBatteryThreshold, value) }
    public func setPlaysSoundOnLowBattery(_ value: Bool) async { await update(\.playsSoundOnLowBattery, value) }
    public func setNotifiesOnLowPowerMode(_ value: Bool) async { await update(\.notifiesOnLowPowerMode, value) }

    private func update<Value>(_ keyPath: WritableKeyPath<BatteryPreferences, Value>, _ value: Value) async {
        guard isLoaded else { return }
        var next = preferences
        next[keyPath: keyPath] = value
        preferences = next
        do {
            try await updateBatteryPreferencesUseCase.execute(UpdateBatteryPreferencesCommand(preferences: next))
        } catch {
            preferences = confirmed
        }
    }
}
