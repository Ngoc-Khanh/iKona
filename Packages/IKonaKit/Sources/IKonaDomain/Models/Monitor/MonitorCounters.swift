/// Cumulative CPU ticks in the four Mach states.
public struct MonitorCPUTicks: Sendable, Equatable {
    public let user: UInt64
    public let system: UInt64
    public let idle: UInt64
    public let nice: UInt64

    public init(user: UInt64, system: UInt64, idle: UInt64, nice: UInt64) {
        self.user = user
        self.system = system
        self.idle = idle
        self.nice = nice
    }
}

/// Cumulative link-layer bytes for a single interface.
public struct MonitorNetworkBytes: Sendable, Equatable {
    public let sent: UInt64
    public let received: UInt64

    public init(sent: UInt64, received: UInt64) {
        self.sent = sent
        self.received = received
    }
}

/// Raw readings from the CPU and memory sensors, which can fail independently.
public struct MonitorCounters: Sendable, Equatable {
    public let cpu: MonitorCPUTicks?
    public let memory: MonitorMemory?

    public init(cpu: MonitorCPUTicks?, memory: MonitorMemory?) {
        self.cpu = cpu
        self.memory = memory
    }
}
