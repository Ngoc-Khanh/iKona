import IKonaDomain
import SwiftUI

/// The card's colours; they stay inside the feature (DESIGN.md §Colour).
extension BatteryNoticeKind {
    /// Whether the notice is about the charger being in, which draws the bolt.
    var isCharging: Bool { self == .charging || self == .timeToFull }

    /// The level fill and the pulse.
    var fill: Color {
        switch self {
        case .charging, .timeToFull: Self.color(0x32D74B)
        case .lowBattery: Self.color(0xFF4757)
        case .lowPowerMode: Self.color(0xFBBD3A)
        }
    }

    /// The drawn battery's body and cap.
    var shell: Color {
        switch self {
        case .charging, .timeToFull: Self.color(0x1D6B32)
        case .lowBattery: Self.color(0x7F1F27)
        case .lowPowerMode: Self.color(0x000000)
        }
    }

    /// Low Power Mode's is solid, the level's own colour, with a black battery on it.
    var capsule: Color {
        switch self {
        case .charging, .timeToFull: Self.color(0x0B2A14)
        case .lowBattery: Self.color(0x2D0D12)
        case .lowPowerMode: fill
        }
    }

    var subtitleColor: Color {
        self == .lowPowerMode ? fill : Self.color(0x76767C)
    }

    private static func color(_ hex: UInt32) -> Color {
        Color(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
              blue: Double(hex & 0xFF) / 255)
    }
}
