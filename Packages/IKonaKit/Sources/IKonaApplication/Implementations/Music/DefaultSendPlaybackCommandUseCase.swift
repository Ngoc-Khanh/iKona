import IKonaDomain

public struct DefaultSendPlaybackCommandUseCase: SendPlaybackCommandUseCase {
    private let nowPlayingSource: any NowPlayingSource

    public init(nowPlayingSource: any NowPlayingSource) {
        self.nowPlayingSource = nowPlayingSource
    }

    public func execute(_ command: SendPlaybackCommandCommand) async throws {
        try await nowPlayingSource.send(command.command)
    }
}
