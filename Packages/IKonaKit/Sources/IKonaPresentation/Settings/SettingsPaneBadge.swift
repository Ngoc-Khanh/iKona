import SwiftUI

/// A tag beside a pane's name in the Settings sidebar.
public enum SettingsPaneBadge: Sendable, Equatable {
    /// The feature is announced but not in this build yet; its pane only describes it.
    case soon

    var title: Text {
        switch self {
        case .soon: Text("Soon", bundle: .module)
        }
    }
}
