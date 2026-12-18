import IKonaDomain

public struct UpdateBatteryPreferencesCommand: Sendable, Equatable {
    public let preferences: BatteryPreferences

    public init(preferences: BatteryPreferences) {
        self.preferences = preferences
    }
}

public protocol UpdateBatteryPreferencesUseCase: UseCase<UpdateBatteryPreferencesCommand, Void> {}
