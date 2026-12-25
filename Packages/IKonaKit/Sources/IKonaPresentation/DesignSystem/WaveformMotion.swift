import SwiftUI

/// The motion of the waveform's bars: a few times a second each bar picks a new level and springs to it.
/// It is sampled once into a loop, which `WaveformBars` hands to Core Animation to play.
nonisolated enum WaveformMotion {
    /// How long a bar heads for one level before picking the next.
    static let step = 0.2
    /// Samples in a step, for 60 a second.
    static let samplesPerStep = 12
    /// Long enough that the repetition does not show.
    static let stepsPerLoop = 60
    static let duration = step * Double(stepsPerLoop)
    static let springDuration = step * 1.6
    static let springBounce = 0.25
    /// How long a bar takes to reach a measured level: one frame of the levels.
    static let levelDuration = 1.0 / 20

    /// The bar's level at each sample, as a share of its dancing range.
    static func levels(bar: Int) -> [Double] {
        let spring = Spring(duration: springDuration, bounce: springBounce)
        let deltaTime = step / Double(samplesPerStep)
        var level = target(bar: bar, tick: stepsPerLoop - 1)
        var velocity = 0.0
        var loop: [Double] = []
        // The first pass only brings the spring to the state the loop both starts and ends in.
        for pass in 0..<2 {
            for tick in 0..<stepsPerLoop {
                let goal = target(bar: bar, tick: tick)
                for _ in 0..<samplesPerStep {
                    spring.update(value: &level, velocity: &velocity, target: goal, deltaTime: deltaTime)
                    if pass == 1 { loop.append(level) }
                }
            }
        }
        return loop
    }

    /// A level from a cheap hash, so neighbouring bars and ticks differ.
    private static func target(bar: Int, tick: Int) -> Double {
        var hash = UInt64(bitPattern: Int64(tick &* 31 &+ bar &* 7919))
        hash = (hash ^ (hash >> 33)) &* 0xff51afd7ed558ccd
        hash ^= hash >> 33
        return 0.25 + 0.75 * Double(hash % 1000) / 999
    }
}
