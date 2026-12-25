import IKonaDomain

public struct SendPlaybackCommandCommand: Sendable, Equatable {
    public let command: PlaybackCommand

    public init(command: PlaybackCommand) {
        self.command = command
    }
}

/// Sends a transport command (play, pause, skip, seek) to the now-playing app.
public protocol SendPlaybackCommandUseCase: UseCase<SendPlaybackCommandCommand, Void> {}
