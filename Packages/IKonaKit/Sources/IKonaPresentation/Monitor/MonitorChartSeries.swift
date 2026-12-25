import Foundation
import IKonaDomain

/// One deduplicated series in the current visible sampling session. Missing stamps are not observations.
struct MonitorChartSeries {
    struct Point {
        let sampledAt: Date
        let value: Double
    }

    static let window = Duration.seconds(60) / .seconds(1)
    private static let maximumJoinGap = Duration.seconds(5) / .seconds(1)
    let segments: [[Point]]
    let latest: Date?
    var domain: ClosedRange<Date>? {
        latest.map { $0.addingTimeInterval(-Self.window)...$0 }
    }

    init(readings: [MonitorReading], stamp: KeyPath<MonitorReading, MonitorSampleStamp?>,
         value: (MonitorReading) -> Double?) {
        var samples: [UInt64: (stamp: MonitorSampleStamp, value: Double?)] = [:]
        for reading in readings {
            guard let stamp = reading[keyPath: stamp] else { continue }
            samples[stamp.sequence] = (stamp, value(reading))
        }
        let ordered = samples.values.sorted { $0.stamp.sequence < $1.stamp.sequence }
        let latest = ordered.map(\.stamp.sampledAt).max()
        self.latest = latest
        let cutoff = latest?.addingTimeInterval(-Self.window) ?? .distantPast
        var result: [[Point]] = []
        var previous: MonitorSampleStamp?
        for (stamp, value) in ordered {
            guard !(stamp.sampledAt < cutoff), let value, value.isFinite else {
                previous = nil
                continue
            }
            let point = Point(sampledAt: stamp.sampledAt, value: value)
            if let previous, previous.segment == stamp.segment, !(stamp.sampledAt < previous.sampledAt),
               stamp.sampledAt.timeIntervalSince(previous.sampledAt) <= Self.maximumJoinGap {
                result[result.count - 1].append(point)
            } else {
                result.append([point])
            }
            previous = stamp
        }
        segments = result
    }
}
