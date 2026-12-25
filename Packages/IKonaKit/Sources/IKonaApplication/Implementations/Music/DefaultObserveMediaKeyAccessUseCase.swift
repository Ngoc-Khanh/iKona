import IKonaDomain

public struct DefaultObserveMediaKeyAccessUseCase: ObserveMediaKeyAccessUseCase {
    private let mediaKeySource: any MediaKeySource

    public init(mediaKeySource: any MediaKeySource) {
        self.mediaKeySource = mediaKeySource
    }

    public func execute(_ command: Void) async throws -> ObserveMediaKeyAccessResult {
        ObserveMediaKeyAccessResult(isGranted: await mediaKeySource.accessChanges())
    }
}
