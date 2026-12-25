/// What the now-playing app plays after the current track or queue ends.
public enum RepeatMode: Sendable, Equatable, Hashable {
    case off
    /// Repeats the whole queue.
    case all
    /// Repeats the current track.
    case one

    /// The mode one press of a repeat button selects: off, all, one, then off again.
    public var next: RepeatMode { next(includingOne: true) }

    /// The mode one press selects; without `one` for a player that cannot repeat a single track.
    public func next(includingOne: Bool) -> RepeatMode {
        switch self {
        case .off: .all
        case .all: includingOne ? .one : .off
        case .one: .off
        }
    }
}
