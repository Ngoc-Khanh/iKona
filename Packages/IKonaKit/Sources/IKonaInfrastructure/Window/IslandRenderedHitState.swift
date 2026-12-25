import CoreGraphics

/// Joins draw and window updates from two observers of the same snapshot. Only a matching
/// revision can route clicks; a draw that arrives first waits without becoming interactive.
struct IslandRenderedHitState<Region> {

    private var currentRevision: UInt64 = 0
    private var isActive = false
    private var sample: (revision: UInt64, region: Region?)?

    var region: Region? {
        guard isActive, let sample, sample.revision == currentRevision else { return nil }
        return sample.region
    }

    mutating func apply(revision: UInt64, isActive: Bool) {
        currentRevision = revision
        self.isActive = isActive
        if let sample, sample.revision < revision || (sample.revision == revision && !isActive) {
            self.sample = nil
        }
    }

    /// Returns whether click routing needs a refresh, including when a future draw retires the active region.
    mutating func record(_ region: Region?, revision: UInt64) -> Bool {
        guard revision >= currentRevision, revision >= (sample?.revision ?? 0),
              revision != currentRevision || isActive else { return false }
        let hadActiveRegion = self.region != nil
        sample = (revision, region)
        return revision == currentRevision || hadActiveRegion
    }

    mutating func clearForLayoutChange() {
        sample = nil
    }
}
