import IKonaDomain

public struct GetLaunchAtLoginResult: Sendable, Equatable {
    public let status: LoginItemStatus
    public init(status: LoginItemStatus) { self.status = status }
}

/// Reads whether iKona opens at login, as the system reports it now.
public protocol GetLaunchAtLoginUseCase: UseCase<Void, GetLaunchAtLoginResult> {}
