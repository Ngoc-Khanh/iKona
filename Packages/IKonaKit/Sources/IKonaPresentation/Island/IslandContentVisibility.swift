import SwiftUI

extension EnvironmentValues {
    /// Whether this island content is the layout on screen. The island keeps its compact and expanded
    /// content in the hierarchy at once and hides one; content that redraws on a schedule (a clock, a
    /// countdown) should pause while this is `false`.
    @Entry public var isIslandContentVisible = true
    /// Which opening the content belongs to. It changes once the island has closed and when a pull switches
    /// the content, but not when an alert covers the content and leaves. `nil` outside the island.
    @Entry public var islandOpening: Int?
}
