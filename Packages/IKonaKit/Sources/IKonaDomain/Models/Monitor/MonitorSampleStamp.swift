import Foundation

/// Identifies one actual sample in a metric series within a visible Monitor session.
/// A missing value can still have a stamp; only a non-nil value is a chart point.
public struct MonitorSampleStamp: Sendable, Hashable {
    public let sampledAt: Date
    public let sequence: UInt64
    /// Do not join points from different segments, even if the intervening unavailable sample was dropped.
    public let segment: UInt64

    public init(sampledAt: Date, sequence: UInt64, segment: UInt64) {
        self.sampledAt = sampledAt
        self.sequence = sequence
        self.segment = segment
    }
}
