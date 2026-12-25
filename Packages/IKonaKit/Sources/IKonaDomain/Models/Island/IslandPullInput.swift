/// What the fingers or the wheel do over the open island, in points the content would move:
/// positive moves it down.
public enum IslandPullInput: Sendable, Equatable {
    case began
    /// The fingers moved, or the wheel turned.
    case moved(Double)
    case ended
    /// The system took the gesture away.
    case cancelled
    /// The wheel was pressed, which switches the content without a pull.
    case clicked
}
