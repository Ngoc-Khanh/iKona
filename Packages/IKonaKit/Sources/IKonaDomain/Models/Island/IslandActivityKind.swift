/// Identifies which content provider draws an activity, such as "demo", "music" or "timer".
public struct IslandActivityKind: Sendable, Hashable, ExpressibleByStringLiteral {
    public let rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public init(stringLiteral value: String) {
        self.init(value)
    }
}

public extension IslandActivityKind {
    /// The Debug-only demo activity used to exercise the island before real features exist.
    static let demo: IslandActivityKind = "demo"
    static let monitor: IslandActivityKind = "monitor"
}
