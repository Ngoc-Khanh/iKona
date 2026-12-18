import SwiftUI

extension EnvironmentValues {
    /// Whether this island content is the layout on screen. The island keeps its compact and expanded
    /// content in the hierarchy at once and hides one; content that redraws on a schedule (a clock, a
    /// countdown) should pause while this is `false`.
    @Entry public var isIslandContentVisible = true
}
