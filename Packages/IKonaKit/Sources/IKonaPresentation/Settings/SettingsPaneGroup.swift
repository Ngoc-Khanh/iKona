import SwiftUI

/// A heading in the Settings sidebar, in the order the sidebar shows them.
public enum SettingsPaneGroup: CaseIterable, Sendable, Hashable {
    /// The app and the island itself.
    case general
    /// What the island shows on its own: music, usage, battery, the lock screen.
    case activities
    /// HUDs for the Mac's own keys.
    case systemKeys

    var title: Text {
        switch self {
        case .general: Text("General", bundle: .module)
        case .activities: Text("Activities", bundle: .module)
        case .systemKeys: Text("System Keys", bundle: .module)
        }
    }
}
