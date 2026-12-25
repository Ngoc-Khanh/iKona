import IKonaDomain

public struct ObserveMediaKeyAccessResult: Sendable {
    /// Whether iKona may see media keys, first the current answer, then every change.
    public let isGranted: AsyncStream<Bool>

    public init(isGranted: AsyncStream<Bool>) {
        self.isGranted = isGranted
    }
}

/// Streams whether the user granted the Accessibility access media keys need.
public protocol ObserveMediaKeyAccessUseCase: UseCase<Void, ObserveMediaKeyAccessResult> {}
