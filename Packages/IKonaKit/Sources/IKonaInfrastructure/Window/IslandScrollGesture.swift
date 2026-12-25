import CoreGraphics
import IKonaDomain

/// Decides who a scroll over the island belongs to: a list under the pointer, or the island, which it
/// then pulls. Pure: it sees values read from the event, never the event itself.
nonisolated struct IslandScrollGesture {
    enum Phase: Equatable {
        /// Fingers on a trackpad, from the first movement to the lift.
        case began, changed, ended, cancelled
        /// Movement that goes on after the fingers left.
        case momentum
        /// A wheel, which reports no phases.
        case wheel
    }

    struct Sample: Equatable {
        var phase: Phase
        var deltaX: CGFloat = 0
        /// Positive moves the content down.
        var deltaY: CGFloat = 0
        /// A wheel that reports points instead of whole notches.
        var isPrecise = false
        /// The pointer is over the open island.
        var isOverIsland = true
        /// The list under the pointer can still move the way this sample goes.
        var listCanScroll = false
    }

    struct Response: Equatable {
        var inputs: [IslandPullInput] = []
        /// The event goes no further.
        var isConsumed = false
        /// The wheel gives no sign when it stops: wait this turn out, then call `wheelDidRest()`.
        var awaitsWheelRest = false

        static let passed = Response()
    }

    private enum Owner { case nobody, undecided, island, wheelOnIsland, list, wheelOnList, momentumOfPull }

    private var owner = Owner.nobody

    mutating func handle(_ sample: Sample) -> Response {
        switch sample.phase {
        case .began:
            let interrupted = owner == .wheelOnIsland
            owner = sample.isOverIsland ? .undecided : .list
            var response = move(sample)
            if interrupted { response.inputs.insert(.ended, at: 0) }
            return response
        case .changed:
            return move(sample)
        case .ended, .cancelled:
            guard owner == .island else {
                // Only the trackpad's own gesture ends here; a wheel rests instead.
                if owner != .wheelOnIsland { owner = .nobody }
                return .passed
            }
            owner = .momentumOfPull
            return Response(inputs: [sample.phase == .ended ? .ended : .cancelled], isConsumed: true)
        case .momentum:
            return Response(isConsumed: owner == .momentumOfPull)
        case .wheel:
            return turnWheel(sample)
        }
    }

    mutating func wheelDidRest() -> [IslandPullInput] {
        guard owner == .wheelOnIsland || owner == .wheelOnList else { return [] }
        defer { owner = .nobody }
        return owner == .wheelOnIsland ? [.ended] : []
    }

    private mutating func move(_ sample: Sample) -> Response {
        switch owner {
        case .undecided where sample.deltaX != 0 || sample.deltaY != 0:
            guard abs(sample.deltaY) >= abs(sample.deltaX), !sample.listCanScroll else {
                owner = .list
                return .passed
            }
            owner = .island
            return Response(inputs: [.began, .moved(sample.deltaY)], isConsumed: true)
        case .island:
            guard sample.isOverIsland else {
                owner = .momentumOfPull
                return Response(inputs: [.cancelled], isConsumed: true)
            }
            return Response(inputs: sample.deltaY == 0 ? [] : [.moved(sample.deltaY)], isConsumed: true)
        default:
            return .passed
        }
    }

    private mutating func turnWheel(_ sample: Sample) -> Response {
        guard sample.isOverIsland else {
            defer { owner = .nobody }
            return owner == .wheelOnIsland ? Response(inputs: [.cancelled]) : .passed
        }
        guard sample.deltaY != 0, abs(sample.deltaY) >= abs(sample.deltaX) else { return .passed }
        let notch = CGFloat(IslandPullTracker.wheelNotch)
        let step = sample.isPrecise ? min(max(sample.deltaY, -notch), notch) : sample.deltaY > 0 ? notch : -notch
        switch owner {
        case .wheelOnIsland:
            return Response(inputs: [.moved(step)], isConsumed: true, awaitsWheelRest: true)
        case .wheelOnList:
            // A list that reached its end keeps the turn, so scrolling to the end never pulls the island.
            return Response(awaitsWheelRest: true)
        default:
            owner = sample.listCanScroll ? .wheelOnList : .wheelOnIsland
            return sample.listCanScroll ? Response(awaitsWheelRest: true)
                : Response(inputs: [.began, .moved(step)], isConsumed: true, awaitsWheelRest: true)
        }
    }

    /// Whether a list showing `visible` of `document` can move its content by the sign of `deltaY`.
    static func canScroll(visible: CGRect, document: CGRect, isFlipped: Bool, deltaY: CGFloat) -> Bool {
        let above = isFlipped ? visible.minY - document.minY : document.maxY - visible.maxY
        let below = isFlipped ? document.maxY - visible.maxY : visible.minY - document.minY
        return deltaY > 0 ? above > 1 : below > 1
    }
}
