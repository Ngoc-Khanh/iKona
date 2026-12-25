import IKonaDomain

public struct DefaultObserveConnectedDisplaysUseCase: ObserveConnectedDisplaysUseCase {
    private let connectedDisplaySource: any ConnectedDisplaySource

    public init(connectedDisplaySource: any ConnectedDisplaySource) {
        self.connectedDisplaySource = connectedDisplaySource
    }

    public func execute(_ command: Void) async throws -> ObserveConnectedDisplaysResult {
        ObserveConnectedDisplaysResult(displays: await connectedDisplaySource.displays())
    }
}
