/// How the island behaves, as chosen in Settings.
public struct IslandPreferences: Sendable, Equatable {
    public static let `default` = IslandPreferences(
        display: .automatic,
        expandsOnHover: true,
        hoverDelay: .milliseconds(300),
        playsHapticFeedback: true
    )

    /// The hover delays Settings offers.
    public static let hoverDelayRange: ClosedRange<Duration> = .milliseconds(100) ... .seconds(1)

    public var display: IslandDisplay
    /// Whether resting the pointer on the island resting behind the notch expands it. A compact island
    /// opens only on a click.
    public var expandsOnHover: Bool
    /// How long the pointer must rest on the notch before the island expands.
    public var hoverDelay: Duration
    /// Whether a Force Touch trackpad taps each time the pointer enters the island.
    public var playsHapticFeedback: Bool
    /// Whether the expanded island uses the translucent appearance.
    public var appearance: IslandAppearance

    public init(
        display: IslandDisplay,
        expandsOnHover: Bool,
        hoverDelay: Duration,
        playsHapticFeedback: Bool,
        appearance: IslandAppearance = .default
    ) {
        self.display = display
        self.expandsOnHover = expandsOnHover
        self.hoverDelay = hoverDelay
        self.playsHapticFeedback = playsHapticFeedback
        self.appearance = appearance
    }
}
