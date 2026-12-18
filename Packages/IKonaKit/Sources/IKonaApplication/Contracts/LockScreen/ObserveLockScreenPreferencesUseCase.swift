import IKonaDomain

public struct ObserveLockScreenPreferencesResult: Sendable {
    public let preferences: AsyncStream<LockScreenPreferences>

    public init(preferences: AsyncStream<LockScreenPreferences>) { self.preferences = preferences }
}

public protocol ObserveLockScreenPreferencesUseCase: UseCase<Void, ObserveLockScreenPreferencesResult> {}
