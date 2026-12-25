import IKonaDomain

public struct ObserveConnectedDisplaysResult: Sendable {
    /// The displays now, the one with the menu bar first, then every change.
    public let displays: AsyncStream<[ConnectedDisplay]>

    public init(displays: AsyncStream<[ConnectedDisplay]>) {
        self.displays = displays
    }
}

/// Streams the displays the island can be put on.
public protocol ObserveConnectedDisplaysUseCase: UseCase<Void, ObserveConnectedDisplaysResult> {}
