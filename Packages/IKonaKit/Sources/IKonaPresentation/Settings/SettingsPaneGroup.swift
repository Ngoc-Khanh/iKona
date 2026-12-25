import SwiftUI

/// A group of panes in the Settings sidebar, in the order the sidebar shows them.
public enum SettingsPaneGroup: CaseIterable, Sendable, Hashable {
    /// The app and the island itself. It has no heading: it is simply first.
    case general
    /// What stays on the island while it is of use: music, the calendar, usage.
    case onIsland
    /// What appears for a moment when something changes: battery, headphones, the lock.
    case notices
    /// What answers a key press.
    case keys
    /// The app itself: version, updates and credits. Always last.
    case about

    var title: Text? {
        switch self {
        case .general: nil
        case .onIsland: Text("On the Island", bundle: .module)
        case .notices: Text("Notices", bundle: .module)
        case .keys: Text("Keys", bundle: .module)
        case .about: Text(verbatim: "iKona")
        }
    }
}
