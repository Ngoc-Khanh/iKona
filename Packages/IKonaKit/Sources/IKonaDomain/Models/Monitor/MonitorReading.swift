import Foundation

/// CPU fractions from 0 to 1 over an interval. Busy includes user, system and nice time.
public struct MonitorCPUUsage: Sendable, Equatable {
    public let busy: Double
    public let user: Double
    public let system: Double
    public let idle: Double
    public let nice: Double

    public init(busy: Double, user: Double, system: Double, idle: Double, nice: Double) {
        self.busy = busy
        self.user = user
        self.system = system
        self.idle = idle
        self.nice = nice
    }
}

/// Installed memory and independent page-based readings, in bytes.
public struct MonitorMemory: Sendable, Equatable {
    public let totalBytes: UInt64
    /// A VM page-based estimate, not Activity Monitor's Memory Used value.
    public let estimatedUsedBytes: UInt64?
    public let wiredBytes: UInt64?
    /// The compressor's physical footprint, not its uncompressed contents.
    public let compressedBytes: UInt64?

    public init(totalBytes: UInt64, estimatedUsedBytes: UInt64?, wiredBytes: UInt64?, compressedBytes: UInt64?) {
        self.totalBytes = totalBytes
        self.estimatedUsedBytes = estimatedUsedBytes
        self.wiredBytes = wiredBytes
        self.compressedBytes = compressedBytes
    }
}

/// Capacity for the startup volume, in bytes.
public struct MonitorStorage: Sendable, Equatable {
    public let totalBytes: UInt64
    public let freeBytes: UInt64
    public var usedBytes: UInt64 { totalBytes - freeBytes }

    public init(totalBytes: UInt64, freeBytes: UInt64) {
        self.totalBytes = totalBytes
        self.freeBytes = min(freeBytes, totalBytes)
    }
}

/// Aggregate link transfer rates, in bytes per second.
public struct MonitorNetworkRate: Sendable, Equatable {
    public let downloadBytesPerSecond: Double
    public let uploadBytesPerSecond: Double

    public init(downloadBytesPerSecond: Double, uploadBytesPerSecond: Double) {
        self.downloadBytesPerSecond = downloadBytesPerSecond
        self.uploadBytesPerSecond = uploadBytesPerSecond
    }
}

public struct MonitorReading: Sendable, Equatable {
    /// Time of the latest dynamic update, or of the first static reading before counters arrive.
    /// Use the per-series sample stamps for charts, not this merged row timestamp.
    public let sampledAt: Date
    public let cpu: MonitorCPUUsage?
    public let memory: MonitorMemory?
    public let storage: MonitorStorage?
    public let battery: BatteryStatus?
    public let network: MonitorNetworkRate?
    public let cpuSample: MonitorSampleStamp?
    public let memorySample: MonitorSampleStamp?
    public let networkSample: MonitorSampleStamp?

    public init(
        sampledAt: Date,
        cpu: MonitorCPUUsage?,
        memory: MonitorMemory?,
        storage: MonitorStorage?,
        battery: BatteryStatus?,
        network: MonitorNetworkRate?,
        cpuSample: MonitorSampleStamp? = nil,
        memorySample: MonitorSampleStamp? = nil,
        networkSample: MonitorSampleStamp? = nil
    ) {
        self.sampledAt = sampledAt
        self.cpu = cpu
        self.memory = memory
        self.storage = storage
        self.battery = battery
        self.network = network
        self.cpuSample = cpuSample
        self.memorySample = memorySample
        self.networkSample = networkSample
    }
}
