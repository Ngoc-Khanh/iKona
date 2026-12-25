/// Restarts iKona. Implemented in IKonaInfrastructure.
public protocol AppRelauncher: Sendable {
    /// Starts a new instance of the app, then quits this one. Throws `AppSettingsError.relaunchFailed`.
    func relaunch() async throws
}
