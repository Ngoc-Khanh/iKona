/// The published releases of iKona, newest first or in any order. Implemented in IKonaInfrastructure.
public protocol ReleaseSource: Sendable {
    /// Throws `UpdateCheckError`.
    func releases() async throws -> [AppRelease]
}
