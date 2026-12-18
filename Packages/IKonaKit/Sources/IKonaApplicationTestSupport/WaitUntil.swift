import Foundation

/// Polls until `condition` holds or about a second passes.
public func waitUntil(_ condition: () async -> Bool) async -> Bool {
    for _ in 0..<200 {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return false
}
