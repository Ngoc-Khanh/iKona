/// How the island behaves while the screen is locked.
public struct LockScreenPreferences: Sendable, Equatable {
    /// Shows a lock icon in the island on the lock screen.
    public var isEnabled: Bool

    public static let `default` = Self(isEnabled: true)

    public init(isEnabled: Bool) {
        self.isEnabled = isEnabled
    }
}
