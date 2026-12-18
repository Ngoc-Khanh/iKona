import SwiftUI

/// Pops a droplet badge out of the compact island's outer edge while `isShown`, and takes it back in after.
/// Samples a transition from the last displayed pose, not the new resting pose, so an interrupted motion
/// turns around in place. With Reduce Motion the settled badge fades in and out instead. Reports through
/// `islandAdornmentPresence(_:)` while the badge is out or still going back in.
public struct IslandDropletView<Badge: View>: View {
    private let edge: HorizontalEdge
    private let isShown: Bool
    private let pace: Double
    private let badge: Badge
    private let clock = ContinuousClock()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var restingFrame: IslandDroplet
    @State private var transition: Transition?

    /// - Parameter pace: stretches the motion's timing; 1 is the designed timing, larger is slower.
    public init(edge: HorizontalEdge, isShown: Bool, pace: Double = 1, @ViewBuilder badge: () -> Badge) {
        self.edge = edge
        self.isShown = isShown
        self.pace = pace
        self.badge = badge()
        _restingFrame = State(initialValue: isShown ? .detached : .hidden)
    }

    public var body: some View {
        if reduceMotion {
            IslandDropletMask(edge: edge, droplet: .detached) { badge }
                .opacity(isShown ? 1 : 0)
                .animation(IslandAnimation.compactAdornmentFade, value: isShown)
                .islandAdornmentPresence(isShown)
        } else {
            liquid
                .islandAdornmentPresence(transition != nil || restingFrame != .hidden)
        }
    }

    private var liquid: some View {
        TimelineView(.animation(paused: transition == nil)) { _ in
            IslandDropletMask(edge: edge, droplet: transition?.frame(at: clock.now) ?? restingFrame) { badge }
        }
        .onChange(of: isShown) { _, showing in
            let now = clock.now
            let current = transition?.frame(at: now) ?? restingFrame
            transition = Transition(start: now, from: current, showing: showing, pace: pace)
        }
        .task(id: transition?.start) {
            guard let transition else { return }
            do {
                try await clock.sleep(until: transition.start + .seconds(transition.timeline.duration))
            } catch {
                return
            }
            guard !Task.isCancelled, self.transition?.start == transition.start else { return }
            restingFrame = transition.target
            self.transition = nil
        }
    }

    private struct Transition {
        let start: ContinuousClock.Instant
        let timeline: KeyframeTimeline<IslandDroplet>
        let target: IslandDroplet

        init(start: ContinuousClock.Instant, from current: IslandDroplet, showing: Bool, pace: Double) {
            self.start = start
            target = showing ? .detached : .hidden
            timeline = KeyframeTimeline(initialValue: current) {
                IslandDroplet.keyframes(from: current, showing: showing, pace: pace)
            }
        }

        func frame(at time: ContinuousClock.Instant) -> IslandDroplet {
            let elapsed = start.duration(to: time) / .seconds(1)
            return elapsed >= timeline.duration ? target : timeline.value(time: max(0, elapsed))
        }
    }
}

#if DEBUG
#Preview("Droplet") {
    @Previewable @State var isShown = false
    VStack(spacing: 16) {
        IslandDropletView(edge: .trailing, isShown: isShown) {
            Image(systemName: "forward.end.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
        }
        Button { isShown.toggle() } label: { Text(verbatim: isShown ? "Hide" : "Show") }
    }
    .padding()
    .background(.gray)
}
#endif
