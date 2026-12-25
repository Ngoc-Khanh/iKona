import Foundation

/// The low battery ring's cycle: it grows from the fill, fades and rests.
nonisolated enum BatteryPulse {
    static let cycle = PulsingRing.Cycle(
        duration: .seconds(2),
        // Grown at 0.6 s, gone at 1.2 s, then at rest until the next cycle.
        keyTimes: [0, 0.3, 0.6, 1],
        sizes: [
            CGSize(width: 13, height: 20), CGSize(width: 27, height: 29),
            CGSize(width: 31, height: 31), CGSize(width: 31, height: 31),
        ],
        opacities: [1, 0.75, 0, 0]
    )
}
