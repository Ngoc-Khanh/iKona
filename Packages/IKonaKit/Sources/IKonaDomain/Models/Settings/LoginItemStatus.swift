/// Whether iKona opens at login, as the system reports it.
public enum LoginItemStatus: Sendable, Equatable {
    case enabled
    case disabled
    /// Registered, but the user must approve it in System Settings › General › Login Items.
    case requiresApproval
}
