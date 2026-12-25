/// The sound one app is playing, as levels.
public protocol AudioLevelSource: Sendable {
    /// The levels of the app `bundleID`, many times a second, until the stream is no longer read. `nil` is
    /// silence, which is also all that a refused permission delivers. Finishes at once when the app's
    /// audio cannot be tapped.
    func levelChanges(of bundleID: String) async -> AsyncStream<AudioLevels?>
}
