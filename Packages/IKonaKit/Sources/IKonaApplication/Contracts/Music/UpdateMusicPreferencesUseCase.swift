import IKonaDomain

public struct UpdateMusicPreferencesCommand: Sendable, Equatable {
    public let preferences: MusicPreferences

    public init(preferences: MusicPreferences) {
        self.preferences = preferences
    }
}

/// Saves the music preferences.
public protocol UpdateMusicPreferencesUseCase: UseCase<UpdateMusicPreferencesCommand, Void> {}
