/// Local system counters and capacity. A missing reading is not a valid zero.
public protocol MonitorMetricsSource: Sendable {
    func readSystemCounters() async -> MonitorCounters
    /// Keys identify interfaces across samples; an empty snapshot means no eligible links were observed.
    func readNetworkCounters() async -> [String: MonitorNetworkBytes]?
    func readStorage() async -> MonitorStorage?
}
