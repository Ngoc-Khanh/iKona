/// Whether the now-playing app plays its queue in random order.
public enum ShuffleMode: Sendable, Equatable, Hashable {
    case off
    case on

    /// The mode one press of a shuffle button selects.
    public var toggled: ShuffleMode {
        self == .off ? .on : .off
    }
}
