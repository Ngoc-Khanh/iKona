/// The island's geometry on the screen it currently uses.
public struct IslandLayout: Sendable, Equatable {
    /// The most extra compact room a feature may request per side.
    public static let maximumCompactExtent: Double = 120

    public let compactSize: IslandSize
    public let expandedSize: IslandSize
    /// Width of the camera housing; `0` on a screen without a notch.
    public let notchWidth: Double
    /// How much larger than the notch the hidden island rests, in total width and height.
    public let restingPadding: IslandSize

    public init(
        compactSize: IslandSize,
        expandedSize: IslandSize,
        notchWidth: Double,
        restingPadding: IslandSize = IslandSize(width: 0, height: 0)
    ) {
        self.compactSize = compactSize
        self.expandedSize = expandedSize
        self.notchWidth = notchWidth
        self.restingPadding = restingPadding
    }

    public var hasNotch: Bool {
        notchWidth > 0
    }

    /// This layout with an expanded island of `preferred` size, for content that needs less than the
    /// standard expanded island. Each side stays between the compact and the standard expanded size, so the
    /// island still fits the panel built for this layout.
    public func withExpandedSize(fitting preferred: IslandSize) -> IslandLayout {
        IslandLayout(
            compactSize: compactSize,
            expandedSize: IslandSize(
                width: min(max(preferred.width, compactSize.width), expandedSize.width),
                height: min(max(preferred.height, compactSize.height), expandedSize.height)
            ),
            notchWidth: notchWidth,
            restingPadding: restingPadding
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
