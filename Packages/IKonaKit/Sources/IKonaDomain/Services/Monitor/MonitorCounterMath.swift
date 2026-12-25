/// Converts consecutive counter samples into interval readings without storing a baseline.
public struct MonitorCounterMath: Sendable {
    public init() {}

    public func cpuUsage(from previous: MonitorCPUTicks, to current: MonitorCPUTicks) -> MonitorCPUUsage? {
        guard let user = delta(from: previous.user, to: current.user),
              let system = delta(from: previous.system, to: current.system),
              let idle = delta(from: previous.idle, to: current.idle),
              let nice = delta(from: previous.nice, to: current.nice) else { return nil }
        let busy = user + system + nice
        let total = busy + idle
        guard total > 0 else { return nil }
        return MonitorCPUUsage(busy: busy / total, user: user / total, system: system / total,
                               idle: idle / total, nice: nice / total)
    }

    public func networkRate(
        from previous: [String: MonitorNetworkBytes]?,
        to current: [String: MonitorNetworkBytes]?,
        elapsed: Duration
    ) -> MonitorNetworkRate? {
        guard elapsed > .zero, let previous, let current, !previous.isEmpty,
              previous.count == current.count else { return nil }
        var downloaded: Double = 0
        var uploaded: Double = 0
        for (index, before) in previous {
            guard let after = current[index],
                  let received = delta(from: before.received, to: after.received),
                  let sent = delta(from: before.sent, to: after.sent) else { return nil }
            downloaded += received
            uploaded += sent
        }
        let (seconds, attoseconds) = elapsed.components
        let elapsedSeconds = Double(seconds) + Double(attoseconds) / 1e18
        return MonitorNetworkRate(downloadBytesPerSecond: downloaded / elapsedSeconds,
                                  uploadBytesPerSecond: uploaded / elapsedSeconds)
    }

    private func delta(from previous: UInt64, to current: UInt64) -> Double? {
        let (difference, underflow) = current.subtractingReportingOverflow(previous)
        return underflow ? nil : Double(difference)
    }
}
