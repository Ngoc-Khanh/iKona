import IKonaDomain

/// Records the apps it was asked to bring forward.
actor SpyAppActivator: AppActivator {
    private(set) var activatedBundleIDs: [String] = []
    private let fails: Bool

    init(fails: Bool = false) { self.fails = fails }

    func activate(bundleID: String) throws {
        activatedBundleIDs.append(bundleID)
        if fails { throw MusicError.playerUnavailable }
    }
}
