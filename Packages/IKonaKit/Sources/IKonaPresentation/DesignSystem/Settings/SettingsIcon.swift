import SwiftUI

/// What a Settings pane shows on its tile: an SF Symbol drawn in white, or a bundled image drawn in its own
/// colours, such as a feature's mascot.
public enum SettingsIcon: Sendable, Equatable {
    case symbol(String)
    /// An image in an asset catalog. The resource names its bundle, so a pane can bring its own image.
    case image(ImageResource)
}
