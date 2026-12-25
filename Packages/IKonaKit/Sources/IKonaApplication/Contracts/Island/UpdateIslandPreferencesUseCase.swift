import IKonaDomain

public struct UpdateIslandPreferencesCommand: Sendable, Equatable {
    public let preferences: IslandPreferences

    public init(preferences: IslandPreferences) {
        self.preferences = preferences
    }
}

/// Saves the island preferences. Throws `IslandPreferencesError.hoverDelayOutOfRange` when the delay
/// lies outside `IslandPreferences.hoverDelayRange`.
public protocol UpdateIslandPreferencesUseCase: UseCase<UpdateIslandPreferencesCommand, Void> {}
