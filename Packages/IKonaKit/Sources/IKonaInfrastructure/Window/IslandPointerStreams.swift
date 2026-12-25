import IKonaDomain

/// Publishes hit-region changes and keeps real pointer exits distinct from geometry changes.
@MainActor
final class IslandPointerStreams {
    private(set) var region: IslandHoverRegion?
    private var awaitsMovementOutside = false
    private var waitsForMovementToCollapse = false
    private var insideContinuations: [Int: AsyncStream<Bool>.Continuation] = [:]
    private var regionContinuations: [Int: AsyncStream<IslandHoverRegion?>.Continuation] = [:]
    private var updateContinuations: [Int: AsyncStream<IslandPointerUpdate>.Continuation] = [:]
    private var nextSubscriberID = 0

    isolated deinit {
        insideContinuations.values.forEach { $0.finish() }
        regionContinuations.values.forEach { $0.finish() }
        updateContinuations.values.forEach { $0.finish() }
    }

    func insideChanges() -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream.makeStream(of: Bool.self, bufferingPolicy: .bufferingNewest(1))
        let id = makeSubscriberID()
        insideContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.insideContinuations[id] = nil }
        }
        continuation.yield(region != nil)
        return stream
    }

    func regionChanges() -> AsyncStream<IslandHoverRegion?> {
        let (stream, continuation) = AsyncStream.makeStream(
            of: IslandHoverRegion?.self, bufferingPolicy: .bufferingNewest(1)
        )
        let id = makeSubscriberID()
        regionContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.regionContinuations[id] = nil }
        }
        continuation.yield(region)
        return stream
    }

    func updates() -> AsyncStream<IslandPointerUpdate> {
        let (stream, continuation) = AsyncStream.makeStream(of: IslandPointerUpdate.self)
        let id = makeSubscriberID()
        updateContinuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { @MainActor in self?.updateContinuations[id] = nil }
        }
        continuation.yield(IslandPointerUpdate(
            region: region, isFromMovement: false, waitsForMovementToCollapse: waitsForMovementToCollapse
        ))
        return stream
    }

    func update(region: IslandHoverRegion?, isFromMovement: Bool, expandedSizeChanged: Bool = false) {
        let changed = region != self.region
        let confirmsExit = region == nil && isFromMovement && awaitsMovementOutside
        guard changed || confirmsExit else { return }
        let wasInside = self.region != nil
        self.region = region
        // On geometry-only exit, send the next real outside sample even if the region stays nil.
        if region == nil { awaitsMovementOutside = !isFromMovement }
        waitsForMovementToCollapse = region == nil && !isFromMovement && expandedSizeChanged
        let update = IslandPointerUpdate(
            region: region, isFromMovement: isFromMovement, waitsForMovementToCollapse: waitsForMovementToCollapse
        )
        updateContinuations.values.forEach { $0.yield(update) }
        if changed { regionContinuations.values.forEach { $0.yield(region) } }
        if wasInside != (region != nil) { insideContinuations.values.forEach { $0.yield(region != nil) } }
    }

    private func makeSubscriberID() -> Int {
        defer { nextSubscriberID += 1 }
        return nextSubscriberID
    }
}
