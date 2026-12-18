import IKonaApplicationTestSupport

/// Polls `condition` on the main actor until it holds or `timeout` elapses. The default is generous
/// because a busy CI runner can starve the main actor for over a second.
@MainActor
public func eventually(timeout: Duration = .seconds(5), _ condition: () async -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while await !condition() {
        guard clock.now < deadline else { return false }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return true
}
