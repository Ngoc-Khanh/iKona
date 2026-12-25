/// Keeps the island visible above the lock screen. Implemented by the window adapter in Infrastructure.
public protocol IslandLockScreenPresenter: Sendable {
    /// Raises the island above the lock screen and stops it from taking the pointer there.
    /// Returns `false` when the system offers no way to do so; the island then stays where it was.
    func showOnLockScreen() async -> Bool

    /// Returns the island to the desktop. Does nothing when it is not on the lock screen.
    func removeFromLockScreen() async
}
