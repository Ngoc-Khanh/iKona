import IKonaDomain

public struct DefaultObserveMediaKeysUseCase: ObserveMediaKeysUseCase {
    private let mediaKeySource: any MediaKeySource

    public init(mediaKeySource: any MediaKeySource) {
        self.mediaKeySource = mediaKeySource
    }

    public func execute(_ command: Void) async throws -> ObserveMediaKeysResult {
        ObserveMediaKeysResult(presses: await mediaKeySource.mediaKeyPresses())
    }
}
