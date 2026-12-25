import SwiftUI

/// The faint layers drawn over the Settings window's glass: the sidebar, the form's cards and the preview
/// stage share them, so they read as one material.
enum SettingsSurface {
    static let fill = Color.primary.opacity(0.055)
    static let edge = Color.primary.opacity(0.08)
    /// The sidebar panel and the preview stage.
    static let panelRadius: CGFloat = 14
    /// An option's picture.
    static let pictureRadius: CGFloat = 9
}
