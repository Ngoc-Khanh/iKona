/// A media key on the keyboard that iKona shows on the compact island. The system still sends the key to
/// the playing app; iKona only shows that it was pressed.
public enum MediaKey: Sendable, Equatable, CaseIterable {
    case previousTrack
    case nextTrack
}
