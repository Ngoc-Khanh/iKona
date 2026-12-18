/// The Mac's internal battery and Low Power Mode. Implemented in IKonaInfrastructure.
public protocol PowerSourceMonitor: Sendable {
    /// A new stream per call: the current status first, then one value per change. On a Mac without an
    /// internal battery the stream finishes at once.
    func statusChanges() async -> AsyncStream<BatteryStatus>
}
