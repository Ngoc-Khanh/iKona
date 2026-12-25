import IKonaDomain
import SwiftUI

/// The card's content: title and subtitle, and the drawn battery in its capsule.
struct BatteryAlertCard: View {
    private static let capsuleSize = CGSize(width: 68, height: 46)
    private static let glyphLeading: CGFloat = 14

    let kind: BatteryNoticeKind
    let status: BatteryStatus
    /// `nil` draws the capsule without a button.
    var onOpenSettings: (() -> Void)?

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: BatteryFormat.title(kind, status))
                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white)
                    .frame(height: 19)
                Text(verbatim: BatteryFormat.subtitle(kind, status))
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(kind.subtitleColor)
                    .frame(height: 17)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: BatteryFormat.spoken(kind, status)))
            .accessibilityValue(Text(verbatim: BatteryFormat.spokenValue(kind, status)))
            Spacer(minLength: 0)
            if let onOpenSettings {
                Button(action: onOpenSettings) { capsule }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Open Battery settings", bundle: .module))
            } else {
                capsule
            }
        }
    }

    private var capsule: some View {
        BatteryGlyph(level: status.level, fill: kind.fill, shell: kind.shell,
                     boltOutline: kind.isCharging && status.isOnPowerAdapter ? kind.capsule : nil)
            .padding(.leading, Self.glyphLeading)
            .frame(width: Self.capsuleSize.width, height: Self.capsuleSize.height, alignment: .leading)
            .background(kind.capsule, in: Capsule())
            .overlay(alignment: .topLeading) {
                if kind == .lowBattery { BatteryPulseRing(tint: kind.fill, level: status.level) }
            }
            .contentShape(Capsule())
    }
}

/// The ring around the fill. It goes away while the content is hidden and with Reduce Motion.
private struct BatteryPulseRing: View {
    let tint: Color
    let level: Double

    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if isVisible, !reduceMotion {
            // Centred on the fill, inside the 68 × 46 capsule.
            PulsingRing(cycle: BatteryPulse.cycle, tint: tint, lineWidth: 1.5,
                        centerX: 17 + BatteryGlyph.fillWidth(level: level) / 2)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview("Alert card — low") {
    BatteryAlertCard(kind: .lowBattery, status: BatteryStatus(level: 0.1, isOnPowerAdapter: false)) {}
        .padding(20)
        .frame(width: 360)
        .background(.black)
        .environment(\.isIslandContentVisible, true)
}
#endif
