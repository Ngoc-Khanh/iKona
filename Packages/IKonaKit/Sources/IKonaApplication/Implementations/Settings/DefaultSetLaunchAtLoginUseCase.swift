import IKonaDomain

public struct DefaultSetLaunchAtLoginUseCase: SetLaunchAtLoginUseCase {
    private let loginItemService: any LoginItemService
    public init(loginItemService: any LoginItemService) { self.loginItemService = loginItemService }
    public func execute(_ command: SetLaunchAtLoginCommand) async throws -> SetLaunchAtLoginResult {
        try await loginItemService.setEnabled(command.isEnabled)
        return SetLaunchAtLoginResult(status: await loginItemService.status())
    }
}
