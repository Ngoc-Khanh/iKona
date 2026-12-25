/// Reports two-finger scrolls and wheel turns over the open island that no list under them takes, and clicks
/// of the wheel.
public protocol IslandPullSource: Sendable {
    /// Every input, in order. Each call returns a new stream.
    func pullInputs() async -> AsyncStream<IslandPullInput>
}
