import IKonaDomain
import SwiftUI

/// The Battery pane's preview: the charging notice as the current preferences draw it.
struct BatterySettingsIslandPreview: View {
    private static let kind = BatteryNoticeKind.charging
    private static let status = BatteryStatus(level: 0.72, isOnPowerAdapter: true, isCharging: true, timeRemaining: nil)

    let preferences: BatteryPreferences

    var body: some View {
        SettingsPreviewStage(isActive: preferences.isEnabled) {
            SettingsCompactIsland {
                HStack(spacing: 5) {
                    Image(systemName: Self.kind.systemImage)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Self.kind.tint)
                    if !preferences.hidesLabel {
                        Text(verbatim: Self.kind.title)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                    }
                }
            } trailing: {
                HStack(spacing: 5) {
                    if !preferences.hidesPercentage {
                        Text(verbatim: BatteryFormat.percentText(Self.status))
                            .font(.system(size: 10, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    BatteryGlyph(level: Self.status.level, tint: Self.kind.tint, isCharging: true)
                        .scaleEffect(0.85)
                }
            }
        }
    }
}

#Preview {
    VStack {
        BatterySettingsIslandPreview(preferences: .default)
        BatterySettingsIslandPreview(preferences: {
            var preferences = BatteryPreferences.default
            preferences.hidesLabel = true
            return preferences
        }())
    }
    .padding()
    .frame(width: 520)
}
