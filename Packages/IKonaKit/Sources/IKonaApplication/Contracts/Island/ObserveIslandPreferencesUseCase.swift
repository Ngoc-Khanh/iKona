import IKonaDomain

public struct ObserveIslandPreferencesResult: Sendable {
    /// The current preferences first, then every change.
    public let preferences: AsyncStream<IslandPreferences>

    public init(preferences: AsyncStream<IslandPreferences>) {
        self.preferences = preferences
    }
}

/// Streams the island preferences for the Settings pane.
public protocol ObserveIslandPreferencesUseCase: UseCase<Void, ObserveIslandPreferencesResult> {}
