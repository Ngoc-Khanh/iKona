import IKonaDomain

public struct DefaultOpenLoginItemsSettingsUseCase: OpenLoginItemsSettingsUseCase {
    private let loginItemService: any LoginItemService
    public init(loginItemService: any LoginItemService) { self.loginItemService = loginItemService }
    public func execute(_ command: Void) async throws {
        await loginItemService.openSystemSettings()
    }
}
