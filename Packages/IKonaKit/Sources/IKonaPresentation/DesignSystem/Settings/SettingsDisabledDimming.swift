import SwiftUI

extension View {
    /// Fades a row's text or cards while the row is disabled, as its control does by itself. A grouped
    /// form leaves labels at full strength.
    public func settingsDimsWhenDisabled() -> some View {
        modifier(SettingsDisabledDimming())
    }
}

private struct SettingsDisabledDimming: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content.opacity(isEnabled ? 1 : 0.5)
    }
}
