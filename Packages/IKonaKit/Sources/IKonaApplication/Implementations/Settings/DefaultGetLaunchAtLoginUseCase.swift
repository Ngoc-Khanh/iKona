import IKonaDomain

public struct DefaultGetLaunchAtLoginUseCase: GetLaunchAtLoginUseCase {
    private let loginItemService: any LoginItemService
    public init(loginItemService: any LoginItemService) { self.loginItemService = loginItemService }
    public func execute(_ command: Void) async throws -> GetLaunchAtLoginResult {
        GetLaunchAtLoginResult(status: await loginItemService.status())
    }
}
