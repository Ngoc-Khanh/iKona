import CoreGraphics
import Foundation
import IKonaDomain

/// Follows the screen lock through the distributed notifications the login window posts, and reads the
/// current state from the window server's session dictionary.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class DistributedNotificationScreenLockSource: ScreenLockSource {
    private static let lockedNotification = Notification.Name("com.apple.screenIsLocked")
    private static let unlockedNotification = Notification.Name("com.apple.screenIsUnlocked")
    /// Present and `true` in the session dictionary only while the screen is locked.
    static let sessionLockedKey = "CGSSessionScreenIsLocked"

    private var continuations: [Int: AsyncStream<ScreenLockState>.Continuation] = [:]
    private var nextID = 0
    private var observers: [any NSObjectProtocol] = []

    public init() {}

    isolated deinit {
        continuations.values.forEach { $0.finish() }
        observers.forEach { DistributedNotificationCenter.default().removeObserver($0) }
    }

    public func lockStates() async -> AsyncStream<ScreenLockState> {
        let (stream, continuation) = AsyncStream.makeStream(of: ScreenLockState.self)
        let id = nextID
        nextID += 1
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in Task { @MainActor in self?.remove(id) } }
        startObserving()
        continuation.yield(Self.state(fromSession: CGSessionCopyCurrentDictionary() as? [String: Any]))
        return stream
    }

    /// The lock state recorded in a window-server session dictionary; no dictionary means no lock.
    static func state(fromSession dictionary: [String: Any]?) -> ScreenLockState {
        (dictionary?[sessionLockedKey] as? Bool ?? false) ? .locked : .unlocked
    }

    private func startObserving() {
        guard observers.isEmpty else { return }
        let center = DistributedNotificationCenter.default()
        for (name, state) in [(Self.lockedNotification, ScreenLockState.locked), (Self.unlockedNotification, .unlocked)] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.publish(state) }
            })
        }
    }

    private func publish(_ state: ScreenLockState) {
        continuations.values.forEach { $0.yield(state) }
    }

    private func remove(_ id: Int) {
        continuations[id] = nil
        guard continuations.isEmpty else { return }
        observers.forEach { DistributedNotificationCenter.default().removeObserver($0) }
        observers = []
    }
}
