/// The island's geometry on the screen it currently uses.
public struct IslandLayout: Sendable, Equatable {
    /// The most extra compact room a feature may request per side.
    public static let maximumCompactExtent: Double = 120

    public let compactSize: IslandSize
    public let expandedSize: IslandSize
    /// Largest expanded body that leaves room for the host transition on this screen.
    public let maximumExpandedSize: IslandSize
    /// Width of the camera housing; `0` on a screen without a notch.
    public let notchWidth: Double
    public let screenWidth: Double?
    /// How much larger than the notch the hidden island rests, in total width and height.
    public let restingPadding: IslandSize
    /// Identifies the screen geometry independently of the activity's current body size.
    public let revision: UInt64
    /// `ConnectedDisplay.id` of the screen, or `nil` when the system does not give one.
    public let displayID: ConnectedDisplay.ID?

    public init(
        compactSize: IslandSize,
        expandedSize: IslandSize,
        notchWidth: Double,
        restingPadding: IslandSize = IslandSize(width: 0, height: 0),
        maximumExpandedSize: IslandSize? = nil, revision: UInt64 = 0, screenWidth: Double? = nil,
        displayID: ConnectedDisplay.ID? = nil
    ) {
        self.compactSize = compactSize
        self.expandedSize = expandedSize
        self.maximumExpandedSize = maximumExpandedSize ?? expandedSize
        self.notchWidth = notchWidth
        self.restingPadding = restingPadding
        self.revision = revision
        self.screenWidth = screenWidth
        self.displayID = displayID
    }

    public var hasNotch: Bool {
        notchWidth > 0
    }

    /// Resolves a provider request against the base layout. Only an explicit preference may grow it.
    public func resolvedExpandedSize(fitting preferred: IslandSize, permitsGrowth: Bool) -> IslandSize {
        let limit = permitsGrowth ? maximumExpandedSize : expandedSize
        return IslandSize(
            width: min(max(preferred.width, compactSize.width), limit.width),
            height: min(max(preferred.height, compactSize.height), limit.height)
        )
    }

    /// Applies a host-resolved size, checking the physical limit again if the screen has changed.
    public func withExpandedSize(fitting preferred: IslandSize) -> IslandLayout {
        IslandLayout(
            compactSize: compactSize,
            expandedSize: resolvedExpandedSize(fitting: preferred, permitsGrowth: true),
            notchWidth: notchWidth,
            restingPadding: restingPadding,
            maximumExpandedSize: maximumExpandedSize, revision: revision, screenWidth: screenWidth,
            displayID: displayID
        )
    }

    /// The same screen with a compact island of another width; the card and its limits stay.
    public func withCompactWidth(_ width: Double) -> IslandLayout {
        IslandLayout(
            compactSize: IslandSize(width: width, height: compactSize.height), expandedSize: expandedSize,
            notchWidth: notchWidth, restingPadding: restingPadding,
            maximumExpandedSize: maximumExpandedSize, revision: revision, screenWidth: screenWidth,
            displayID: displayID
        )
    }

    /// The island's size in `mode`. A hidden island shrinks to the notch plus `restingPadding`, or keeps
    /// its compact size (and fades) on a screen without one.
    public func size(for mode: IslandMode) -> IslandSize {
        switch mode {
        case .hidden:
            hasNotch
                ? IslandSize(
                    width: notchWidth + restingPadding.width,
                    height: compactSize.height + restingPadding.height
                )
                : compactSize
        case .compact:
            compactSize
        case .expanded:
            expandedSize
        }
    }
}
