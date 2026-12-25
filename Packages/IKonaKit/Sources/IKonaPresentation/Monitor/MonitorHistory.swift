import Foundation
import IKonaDomain

/// Retains actual observations independently of the merged live reading. Missing values with a
/// stamp still mark a break in the series; missing stamps do not create or replace observations.
struct MonitorHistory {
    private static let window: Duration = .seconds(60)
    // The workers run at nominal 1 Hz. Leave headroom for a full minute including both endpoints.
    private static let seriesLimit = 121
    private var cpu = Series<MonitorCPUUsage>()
    private var memory = Series<MonitorMemory>()
    private var network = Series<MonitorNetworkRate>()

    var rows: [MonitorReading] {
        let cpuRows = cpu.samples.map { stamp, value in
            MonitorReading(sampledAt: stamp.sampledAt, cpu: value, memory: nil, storage: nil, battery: nil,
                           network: nil, cpuSample: stamp)
        }
        let memoryRows = memory.samples.map { stamp, value in
            MonitorReading(sampledAt: stamp.sampledAt, cpu: nil, memory: value, storage: nil, battery: nil,
                           network: nil, memorySample: stamp)
        }
        let networkRows = network.samples.map { stamp, value in
            MonitorReading(sampledAt: stamp.sampledAt, cpu: nil, memory: nil, storage: nil, battery: nil,
                           network: value, networkSample: stamp)
        }
        return (cpuRows + memoryRows + networkRows).sorted { $0.sampledAt < $1.sampledAt }
    }

    mutating func record(_ reading: MonitorReading) {
        cpu.record(reading.cpu, stamp: reading.cpuSample, relativeTo: reading.sampledAt)
        memory.record(reading.memory, stamp: reading.memorySample, relativeTo: reading.sampledAt)
        network.record(reading.network, stamp: reading.networkSample, relativeTo: reading.sampledAt)
    }

    private struct Series<Value> {
        private(set) var samples: [(stamp: MonitorSampleStamp, value: Value?)] = []
        private var lastSequence: UInt64?

        mutating func record(_ value: Value?, stamp: MonitorSampleStamp?, relativeTo latest: Date) {
            if let stamp, lastSequence.map({ stamp.sequence > $0 }) ?? true {
                lastSequence = stamp.sequence
                samples.append((stamp, value))
            }
            samples.removeAll { sample in
                let age = latest.timeIntervalSince(sample.stamp.sampledAt)
                return age < 0 || .seconds(age) > MonitorHistory.window
            }
            if samples.count > MonitorHistory.seriesLimit {
                samples.removeFirst(samples.count - MonitorHistory.seriesLimit)
            }
        }
    }
}
