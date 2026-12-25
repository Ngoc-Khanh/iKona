import SwiftUI

/// Two leading-edge droplets: the inner badge emerges from the island and the outer one from the inner badge.
public struct IslandDropletChainView<InnerBadge: View, OuterBadge: View>: View {
    private let isShown: Bool
    private let pace: Double
    private let innerBadge: InnerBadge
    private let outerBadge: OuterBadge
    private let clock = ContinuousClock()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.islandDropletFit) private var fit
    @State private var restingFrame = IslandDropletChainFrame.hidden
    @State private var transition: Transition?
    @State private var fade = IslandDropletFade()

    public init(
        isShown: Bool, pace: Double = 1, @ViewBuilder innerBadge: () -> InnerBadge,
        @ViewBuilder outerBadge: () -> OuterBadge
    ) {
        self.isShown = isShown
        self.pace = pace.isFinite && pace > 0 ? pace : 1
        self.innerBadge = innerBadge()
        self.outerBadge = outerBadge()
    }

    public var body: some View {
        Group {
            if reduceMotion {
                badges(.resting(shown: true))
                    .opacity(fade.isVisible ? 1 : 0)
                    .islandAdornmentPresence(fade.isPresent)
                    .onChange(of: isShown, initial: true) { _, showing in
                        let ticket = fade.generation + 1
                        withAnimation(IslandAnimation.compactAdornmentFade, completionCriteria: .removed) {
                            _ = fade.update(showing: showing)
                        } completion: {
                            fade.finish(ticket)
                        }
                    }
            } else {
                liquid.islandAdornmentPresence(transition != nil || restingFrame != .hidden)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var liquid: some View {
        TimelineView(.animation(paused: transition == nil)) { _ in
            badges(transition?.frame(at: clock.now) ?? restingFrame)
        }
        .onChange(of: isShown, initial: true) { _, showing in
            let now = clock.now
            let current = transition?.frame(at: now) ?? restingFrame
            let motion = IslandDropletChainMotion(from: current, showing: showing, pace: pace)
            if motion.duration > 0 {
                transition = Transition(start: now, motion: motion)
            } else {
                restingFrame = .resting(shown: showing)
                transition = nil
            }
        }
        .task(id: transition?.start) {
            guard let transition else { return }
            do {
                try await clock.sleep(until: transition.start + .seconds(transition.motion.duration))
            } catch {
                return
            }
            guard !Task.isCancelled, self.transition?.start == transition.start else { return }
            restingFrame = transition.motion.frame(at: transition.motion.duration)
            self.transition = nil
        }
    }

    private func badges(_ frame: IslandDropletChainFrame) -> some View {
        ZStack {
            if frame.cpu.maskOpacity > 0 {
                IslandDropletMask(edge: .leading, droplet: frame.cpu, anchorRadius: IslandDropletChainFrame.anchorRadius) {
                    outerBadge
                }
                .offset(x: -IslandDropletChainFrame.cpuOutset * fit.scale)
            }
            if frame.ram.maskOpacity > 0 {
                IslandDropletMask(edge: .leading, droplet: frame.ram) { innerBadge }
            }
        }
    }

    private struct Transition {
        let start: ContinuousClock.Instant
        let motion: IslandDropletChainMotion

        func frame(at time: ContinuousClock.Instant) -> IslandDropletChainFrame {
            motion.frame(at: start.duration(to: time) / .seconds(1))
        }
    }
}

/// Presence outlives the opacity change so the host can keep a normal departure mounted.
struct IslandDropletFade {
    private(set) var isVisible = false
    private(set) var isPresent = false
    private(set) var generation = 0

    @discardableResult
    mutating func update(showing: Bool) -> Int {
        generation += 1
        isVisible = showing
        if showing { isPresent = true }
        return generation
    }

    mutating func finish(_ ticket: Int) {
        if ticket == generation && !isVisible { isPresent = false }
    }
}

#if DEBUG
#Preview("Droplet chain") {
    IslandDropletChainView(isShown: true) {
        Image(systemName: "memorychip").foregroundStyle(.white)
    } outerBadge: {
        Image(systemName: "cpu").foregroundStyle(.white)
    }
    .padding(100)
}
#endif
