import IKonaDomain

public struct ObserveBatteryPreferencesResult: Sendable {
    public let preferences: AsyncStream<BatteryPreferences>

    public init(preferences: AsyncStream<BatteryPreferences>) {
        self.preferences = preferences
    }
}

public protocol ObserveBatteryPreferencesUseCase: UseCase<Void, ObserveBatteryPreferencesResult> {}
