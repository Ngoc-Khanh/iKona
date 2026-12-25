import IKonaDomain

/// One subscriber's visible Monitor session. The first active update is emitted before reads start.
public enum MonitorSessionUpdate: Sendable, Equatable {
    case inactive
    /// The mode revision changes at each visibility-mode transition, even if an intermediate update
    /// is dropped. Counter and battery updates keep the same revision.
    case active(sessionID: UInt64, mode: IslandMode, reading: MonitorReading?, modeRevision: UInt64 = 0)
}

/// Observes Island visibility and samples separately for each visible session.
public protocol ObserveMonitorReadingsUseCase: UseCase<Void, AsyncStream<MonitorSessionUpdate>> {}
