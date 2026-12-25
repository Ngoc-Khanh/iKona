/// Whether a reading passed a warning threshold the previous one had not.
public struct ClaudeUsageAlertPolicy: Sendable {
    public static let thresholds: [Double] = [0.75, 0.90]

    public init() {}

    public func crosses(previous: ClaudeUsage?, current: ClaudeUsage) -> Bool {
        // A limit that has reset since the previous reading starts over.
        let earlier = previous?.pruned(at: current.readAt).limits ?? []
        return current.limits.contains { limit in
            let before = earlier.first { $0.window == limit.window }?.used ?? 0
            return Self.thresholds.contains { before < $0 && limit.used >= $0 }
        }
    }
}
