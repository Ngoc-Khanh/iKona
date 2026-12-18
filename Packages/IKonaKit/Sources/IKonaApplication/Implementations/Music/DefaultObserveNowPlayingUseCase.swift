import IKonaDomain

public struct DefaultObserveNowPlayingUseCase: ObserveNowPlayingUseCase {
    private let nowPlayingSource: any NowPlayingSource

    public init(nowPlayingSource: any NowPlayingSource) {
        self.nowPlayingSource = nowPlayingSource
    }

    public func execute(_ command: Void) async throws -> ObserveNowPlayingResult {
        ObserveNowPlayingResult(nowPlaying: await nowPlayingSource.nowPlayingChanges())
    }
}
