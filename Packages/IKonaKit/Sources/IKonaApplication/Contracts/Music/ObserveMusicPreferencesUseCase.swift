import IKonaDomain

public struct ObserveMusicPreferencesResult: Sendable {
    /// The current preferences first, then every change.
    public let preferences: AsyncStream<MusicPreferences>

    public init(preferences: AsyncStream<MusicPreferences>) {
        self.preferences = preferences
    }
}

/// Streams the music preferences for the player and the Settings pane.
public protocol ObserveMusicPreferencesUseCase: UseCase<Void, ObserveMusicPreferencesResult> {}
