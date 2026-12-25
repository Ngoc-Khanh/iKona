/// A glance at the playing track below the compact island: the title, artist and album for a moment.
public struct MusicQuickPeek: Sendable, Equatable {
    public static let `default` = MusicQuickPeek(isEnabled: true, showsOnTrackChange: true, duration: .seconds(2))

    /// The peek durations Settings offers.
    public static let durationRange: ClosedRange<Duration> = .seconds(1) ... .seconds(5)

    /// Whether resting the pointer on the compact island's artwork shows the peek.
    public var isEnabled: Bool
    /// Whether a new track shows the peek for `duration`. Applies only while `isEnabled`.
    public var showsOnTrackChange: Bool
    /// How long a new track's peek stays.
    public var duration: Duration

    public init(isEnabled: Bool, showsOnTrackChange: Bool, duration: Duration) {
        self.isEnabled = isEnabled
        self.showsOnTrackChange = showsOnTrackChange
        self.duration = duration
    }
}
