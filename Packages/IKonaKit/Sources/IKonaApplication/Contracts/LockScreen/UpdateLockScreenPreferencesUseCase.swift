import IKonaDomain

public struct UpdateLockScreenPreferencesCommand: Sendable, Equatable {
    public let preferences: LockScreenPreferences

    public init(preferences: LockScreenPreferences) { self.preferences = preferences }
}

public protocol UpdateLockScreenPreferencesUseCase: UseCase<UpdateLockScreenPreferencesCommand, Void> {}
