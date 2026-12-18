/// Reports when the screen locks and unlocks.
public protocol ScreenLockSource: Sendable {
    /// The current state first, then every change. Each call returns a new stream.
    func lockStates() async -> AsyncStream<ScreenLockState>
}
