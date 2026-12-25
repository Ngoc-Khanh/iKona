/// Opens iKona at login. Implemented in IKonaInfrastructure; the system is the source of truth.
public protocol LoginItemService: Sendable {
    func status() async -> LoginItemStatus
    /// Throws `AppSettingsError.loginItemUpdateFailed`.
    func setEnabled(_ isEnabled: Bool) async throws
    /// Opens System Settings › General › Login Items.
    func openSystemSettings() async
}
