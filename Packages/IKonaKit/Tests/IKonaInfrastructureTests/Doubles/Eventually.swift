/// Polls `condition` on the main actor until it holds or `timeout` elapses.
@MainActor
func eventually(timeout: Duration = .seconds(1), _ condition: () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while !condition() {
        guard clock.now < deadline else { return false }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return true
}
