/// Opens the Battery pane of System Settings. Implemented in IKonaInfrastructure.
public protocol BatterySettingsOpener: Sendable {
    /// Throws `BatteryError.settingsUnavailable`.
    func open() async throws
}
