import IKonaDomain
import Testing

@Suite("MonitorCounterMath")
struct MonitorCounterMathTests {
    private let math = MonitorCounterMath()

    @Test("CPU uses the changes between successive samples")
    func cpuUsage() throws {
        let before = MonitorCPUTicks(user: 100, system: 30, idle: 300, nice: 5)
        let after = MonitorCPUTicks(user: 114, system: 37, idle: 379, nice: 5)
        let usage = try #require(math.cpuUsage(from: before, to: after))
        #expect(usage == MonitorCPUUsage(busy: 0.21, user: 0.14, system: 0.07, idle: 0.79, nice: 0))
    }

    @Test("A decrease in any CPU tick field invalidates the interval", arguments: [
        MonitorCPUTicks(user: 99, system: 37, idle: 379, nice: 6),
        MonitorCPUTicks(user: 114, system: 29, idle: 379, nice: 6),
        MonitorCPUTicks(user: 114, system: 37, idle: 299, nice: 6),
        MonitorCPUTicks(user: 114, system: 37, idle: 379, nice: 4),
    ])
    func cpuReset(after: MonitorCPUTicks) {
        let before = MonitorCPUTicks(user: 100, system: 30, idle: 300, nice: 5)
        #expect(math.cpuUsage(from: before, to: after) == nil)
    }

    @Test("Unchanged CPU ticks cannot establish usage")
    func noTickDelta() {
        let ticks = MonitorCPUTicks(user: 100, system: 30, idle: 300, nice: 5)
        #expect(math.cpuUsage(from: ticks, to: ticks) == nil)
    }

    @Test("An all-idle CPU interval has a valid zero busy fraction")
    func idleCPU() {
        let before = MonitorCPUTicks(user: 100, system: 30, idle: 300, nice: 5)
        let after = MonitorCPUTicks(user: 100, system: 30, idle: 400, nice: 5)
        #expect(math.cpuUsage(from: before, to: after) == .init(busy: 0, user: 0, system: 0, idle: 1, nice: 0))
    }

    @Test("CPU subtracts before widening so small deltas near UInt64.max are preserved")
    func smallTickDeltas() {
        let high = UInt64.max
        let before = MonitorCPUTicks(user: high - 1, system: high, idle: high - 2, nice: high - 1)
        let after = MonitorCPUTicks(user: high, system: high, idle: high, nice: high)
        #expect(math.cpuUsage(from: before, to: after) ==
            .init(busy: 0.5, user: 0.25, system: 0, idle: 0.5, nice: 0.25))
    }

    @Test("CPU totals cannot overflow even if every tick delta is large")
    func largeTickDeltas() {
        let before = MonitorCPUTicks(user: 0, system: 0, idle: 0, nice: 0)
        let high = UInt64.max
        let after = MonitorCPUTicks(user: high, system: high, idle: high, nice: high)
        #expect(math.cpuUsage(from: before, to: after) ==
            .init(busy: 0.75, user: 0.25, system: 0.25, idle: 0.25, nice: 0.25))
    }

    @Test("Link byte deltas divided by elapsed seconds give bytes per second")
    func networkRate() {
        let before = ["en0": MonitorNetworkBytes(sent: 200, received: 1_000)]
        let after = ["en0": MonitorNetworkBytes(sent: 1_200, received: 4_000)]
        #expect(math.networkRate(from: before, to: after, elapsed: .seconds(2)) ==
            .init(downloadBytesPerSecond: 1_500, uploadBytesPerSecond: 500))
    }

    @Test("Link rates aggregate over interfaces and use fractional seconds")
    func multipleLinks() {
        let before = ["1": MonitorNetworkBytes(sent: 2, received: 7), "2": .init(sent: 5, received: 10)]
        let after = ["1": MonitorNetworkBytes(sent: 3, received: 10), "2": .init(sent: 7, received: 11)]
        #expect(math.networkRate(from: before, to: after, elapsed: .milliseconds(500)) ==
            .init(downloadBytesPerSecond: 8, uploadBytesPerSecond: 6))
    }

    @Test("Link rates handle near-limit counters and sums above UInt64.max")
    func largeByteDeltas() {
        let high = UInt64.max
        let before = ["1": MonitorNetworkBytes(sent: high - 2, received: 0), "2": .init(sent: high - 3, received: 0)]
        let after = ["1": MonitorNetworkBytes(sent: high, received: high), "2": .init(sent: high, received: high)]
        #expect(math.networkRate(from: before, to: after, elapsed: .seconds(2)) ==
            .init(downloadBytesPerSecond: Double(high), uploadBytesPerSecond: 2.5))
    }

    @Test("An added, removed or replaced link invalidates the interval", arguments: [
        ["1": MonitorNetworkBytes(sent: 9, received: 11), "2": .init(sent: 1, received: 2)],
        [:],
        ["2": MonitorNetworkBytes(sent: 9, received: 11)],
    ])
    func changedLinks(after: [String: MonitorNetworkBytes]) {
        let before = ["1": MonitorNetworkBytes(sent: 5, received: 10)]
        #expect(math.networkRate(from: before, to: after, elapsed: .seconds(1)) == nil)
    }

    @Test("A decrease in either direction discards the whole network interval", arguments: [
        MonitorNetworkBytes(sent: 4, received: 11),
        MonitorNetworkBytes(sent: 6, received: 9),
    ])
    func networkReset(after: MonitorNetworkBytes) {
        let before = ["1": MonitorNetworkBytes(sent: 5, received: 10)]
        #expect(math.networkRate(from: before, to: ["1": after], elapsed: .seconds(1)) == nil)
    }

    @Test("Nonpositive elapsed time cannot produce a network rate", arguments: [Duration.zero, .milliseconds(-1)])
    func nonpositiveInterval(elapsed: Duration) {
        let before = ["1": MonitorNetworkBytes(sent: 5, received: 10)]
        let after = ["1": MonitorNetworkBytes(sent: 6, received: 11)]
        #expect(math.networkRate(from: before, to: after, elapsed: elapsed) == nil)
    }

    @Test("An unchanged link has a valid zero transfer rate")
    func zeroTraffic() {
        let counters = ["1": MonitorNetworkBytes(sent: 5, received: 10)]
        #expect(math.networkRate(from: counters, to: counters, elapsed: .seconds(1)) ==
            .init(downloadBytesPerSecond: 0, uploadBytesPerSecond: 0))
    }

    @Test("Two empty interface sets have no measured transfer rate")
    func noEligibleInterfaces() {
        #expect(math.networkRate(from: [:], to: [:], elapsed: .seconds(1)) == nil)
    }

    @Test("A missing network sample is not zero transfer")
    func missingSample() {
        #expect(math.networkRate(from: nil, to: [:], elapsed: .seconds(1)) == nil)
        #expect(math.networkRate(from: [:], to: nil, elapsed: .seconds(1)) == nil)
    }
}
