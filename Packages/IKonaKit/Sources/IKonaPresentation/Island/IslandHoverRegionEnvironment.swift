import IKonaDomain
import SwiftUI

extension EnvironmentValues {
    /// The region of the compact island under the pointer, or `nil` when the pointer is elsewhere or the
    /// island is not compact. Compact content reacts to it, for example by showing a button where the
    /// pointer rests; a click on the compact island outside such a button expands it.
    @Entry public var islandHoverRegion: IslandHoverRegion?
}
