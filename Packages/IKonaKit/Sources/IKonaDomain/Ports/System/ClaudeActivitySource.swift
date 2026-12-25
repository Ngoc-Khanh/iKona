import Foundation

/// When Claude Code last did something. Implemented in IKonaInfrastructure.
public protocol ClaudeActivitySource: Sendable {
    /// The latest activity already recorded, if any, then every new one. Each call returns a new stream.
    func activity() async -> AsyncStream<Date>
}
