import IKonaDomain
import SwiftUI

/// The Battery pane's preview: the charging card.
struct BatterySettingsIslandPreview: View {
    private static let status = BatteryStatus(
        level: 0.72, isOnPowerAdapter: true, isCharging: true, timeRemaining: .seconds(80 * 60)
    )

    let isActive: Bool

    var body: some View {
        SettingsPreviewStage(isActive: isActive) {
            SettingsExpandedIsland(surface: .solid) {
                BatteryAlertCard(kind: .charging, status: Self.status)
            }
        }
    }
}

#if DEBUG
#Preview {
    BatterySettingsIslandPreview(isActive: true)
        .padding()
        .frame(width: 520)
}
#endif
