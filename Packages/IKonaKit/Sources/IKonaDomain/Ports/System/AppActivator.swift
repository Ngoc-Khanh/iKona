/// Brings an installed app to the front. Implemented in IKonaInfrastructure.
public protocol AppActivator: Sendable {
    /// Activates the app with `bundleID`, launching it if needed, and shows its window. Throws
    /// `MusicError.playerUnavailable`.
    func activate(bundleID: String) async throws
}
