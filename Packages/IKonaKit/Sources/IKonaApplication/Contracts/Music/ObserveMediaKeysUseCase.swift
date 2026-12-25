import IKonaDomain

public struct ObserveMediaKeysResult: Sendable {
    /// One element per press of a media key, while Accessibility access is granted.
    public let presses: AsyncStream<MediaKey>

    public init(presses: AsyncStream<MediaKey>) {
        self.presses = presses
    }
}

/// Streams the keyboard's ⏮ and ⏭ presses, which the playing app also receives.
public protocol ObserveMediaKeysUseCase: UseCase<Void, ObserveMediaKeysResult> {}
