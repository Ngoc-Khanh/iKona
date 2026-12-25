/// How the island behaves, as chosen in Settings.
public struct IslandPreferences: Sendable, Equatable {
    public static let `default` = IslandPreferences(
        display: .automatic,
        expandsOnHover: true,
        hoverDelay: .seconds(1),
        playsHapticFeedback: true
    )

    /// The hover delays Settings offers. At least a second, so compact content has time to react to the
    /// pointer and one passing the top edge opens nothing.
    public static let hoverDelayRange: ClosedRange<Duration> = .seconds(1) ... .seconds(5)

    public var display: IslandDisplay
    /// Whether resting the pointer on the island previews it expanded. When off, only a click opens it.
    public var expandsOnHover: Bool
    /// How long the pointer must rest on the island before the island expands.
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
