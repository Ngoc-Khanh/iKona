/// Reports when Mission Control or a full-screen app covers the island's screen.
///
/// The screen lock takes precedence: while the screen is locked no takeover is reported, so the island can
/// still show on the lock screen.
public protocol ScreenTakeoverSource: Sendable {
    /// The current takeover first, then every change. Each call returns a new stream.
    func takeovers() async -> AsyncStream<ScreenTakeover>
}
