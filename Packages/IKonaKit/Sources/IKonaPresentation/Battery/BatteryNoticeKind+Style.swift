import IKonaDomain
import SwiftUI

extension BatteryNoticeKind {
    var title: String {
        switch self {
        case .charging: String(localized: "Charging", bundle: .module)
        case .lowBattery: String(localized: "Low Battery", bundle: .module)
        case .lowPowerMode: String(localized: "Low Power Mode", bundle: .module)
        }
    }

    var systemImage: String {
        switch self {
        case .charging: "bolt.fill"
        case .lowBattery: "exclamationmark.triangle.fill"
        case .lowPowerMode: "leaf.fill"
        }
    }

    /// The notice's accent; it stays inside the feature (DESIGN.md §Colour).
    var tint: Color {
        switch self {
        case .charging: .green
        case .lowBattery: .red
        case .lowPowerMode: .yellow
        }
    }
}
