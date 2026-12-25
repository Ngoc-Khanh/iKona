import SwiftUI

/// Form sections an edition adds to a core Settings pane.
struct SettingsPaneAddition {
    let sections: AnyView
    /// Keeps the sections up to date; runs together with the pane's own.
    let follow: @MainActor () async -> Void
}
