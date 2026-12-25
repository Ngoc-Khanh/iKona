import IKonaDomain

public struct SetLaunchAtLoginCommand: Sendable, Equatable {
    public let isEnabled: Bool
    public init(isEnabled: Bool) { self.isEnabled = isEnabled }
}

public struct SetLaunchAtLoginResult: Sendable, Equatable {
    /// The status the system reports after the change (it may still require approval).
    public let status: LoginItemStatus
    public init(status: LoginItemStatus) { self.status = status }
}

/// Turns launch at login on or off. Throws `AppSettingsError.loginItemUpdateFailed`.
public protocol SetLaunchAtLoginUseCase: UseCase<SetLaunchAtLoginCommand, SetLaunchAtLoginResult> {}
