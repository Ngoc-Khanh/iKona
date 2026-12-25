/// The processes an app's sound can come from, by bundle ID. A browser plays from a helper process, and
/// Safari from WebKit's GPU process, which other WebKit apps play from too.
nonisolated enum TappedBundleIDs {
    static func of(_ bundleID: String) -> [String] {
        var bundleIDs = [bundleID, bundleID + ".helper"]
        if bundleID.hasPrefix("com.apple.Safari") { bundleIDs.append("com.apple.WebKit.GPU") }
        return bundleIDs
    }
}
