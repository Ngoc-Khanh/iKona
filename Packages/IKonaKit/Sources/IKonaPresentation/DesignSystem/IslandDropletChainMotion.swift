import SwiftUI

/// Frames use outward-facing droplet coordinates; x is relative to the island's leading edge.
struct IslandDropletChainFrame: Equatable {
    static let hidden = Self(ram: .hidden, cpu: .hidden)
    static let anchorRadius = IslandDroplet.detached.radius * IslandDroplet.maskScale
    static let cpuOutset = IslandDroplet.detached.center * IslandDroplet.maskScale + anchorRadius

    var ram: IslandDroplet
    var cpu: IslandDroplet

    var ramX: CGFloat { -ram.center * IslandDroplet.maskScale }
    var cpuX: CGFloat { -Self.cpuOutset - cpu.center * IslandDroplet.maskScale }

    static func resting(shown: Bool) -> Self {
        shown ? Self(ram: .detached, cpu: .detached) : .hidden
    }
}

/// Sequences the same liquid transition for two anchors. Reversal samples the pair before retargeting it.
struct IslandDropletChainMotion {
    private let initial: IslandDropletChainFrame
    private let target: IslandDropletChainFrame
    private let ram: Track?
    private let cpu: Track?
    let duration: TimeInterval

    init(from initial: IslandDropletChainFrame, showing: Bool, pace: Double) {
        self.initial = initial
        target = .resting(shown: showing)
        if showing {
            ram = Track(from: initial.ram, to: target.ram, delay: 0, pace: pace)
            cpu = Track(from: initial.cpu, to: target.cpu, delay: ram?.end ?? 0, pace: pace)
        } else {
            cpu = Track(from: initial.cpu, to: target.cpu, delay: 0, pace: pace)
            ram = Track(from: initial.ram, to: target.ram, delay: cpu?.end ?? 0, pace: pace)
        }
        let total = max(ram?.end ?? 0, cpu?.end ?? 0)
        // RAM fades only once it is behind the body, so the island need not wait for that part.
        duration = showing ? total : min(max(0, total - IslandDroplet.maskFade * pace),
                                         IslandAdornmentDeparture.maximumWait / .seconds(1))
    }

    func frame(at time: TimeInterval) -> IslandDropletChainFrame {
        guard time < duration else { return target }
        return IslandDropletChainFrame(ram: ram?.frame(at: time) ?? initial.ram,
                                       cpu: cpu?.frame(at: time) ?? initial.cpu)
    }

    private struct Track {
        let initial: IslandDroplet
        let target: IslandDroplet
        let delay: TimeInterval
        let timeline: KeyframeTimeline<IslandDroplet>
        var end: TimeInterval { delay + timeline.duration }

        init?(from initial: IslandDroplet, to target: IslandDroplet, delay: TimeInterval, pace: Double) {
            guard initial != target else { return nil }
            guard target != .hidden || initial.maskOpacity > 0 else { return nil }
            self.initial = initial
            self.target = target
            self.delay = delay
            timeline = KeyframeTimeline(initialValue: initial) {
                IslandDroplet.keyframes(from: initial, showing: target == .detached, pace: pace)
            }
        }

        func frame(at time: TimeInterval) -> IslandDroplet {
            if time <= delay { return initial }
            if time + 1e-9 >= end { return target }
            return timeline.value(time: time - delay)
        }
    }
}
