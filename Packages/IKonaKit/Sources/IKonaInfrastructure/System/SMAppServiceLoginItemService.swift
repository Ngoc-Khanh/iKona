import IKonaDomain
import ServiceManagement
import os

/// Launch at login through `SMAppService.mainApp`. The system keeps the state; nothing is cached.
/// Works inside the App Sandbox without extra entitlements. Runs off the main actor.
public nonisolated struct SMAppServiceLoginItemService: LoginItemService {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Settings")

    public init() {}

    public func status() async -> LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        default: .disabled
        }
    }

    public func setEnabled(_ isEnabled: Bool) async throws {
        do {
            if isEnabled {
                try SMAppService.mainApp.register()
            } else {
                try await SMAppService.mainApp.unregister()
            }
        } catch {
            Self.logger.error("Updating the login item failed: \(String(describing: error), privacy: .public)")
            throw AppSettingsError.loginItemUpdateFailed
        }
    }

    public func openSystemSettings() async {
        SMAppService.openSystemSettingsLoginItems()
    }
}
