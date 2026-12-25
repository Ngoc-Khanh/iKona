import IKonaDomain

/// The facts the About pane shows about this build, read by the Composition Root.
public struct AboutInfo: Sendable, Equatable {
    public let version: String
    public let build: String
    public let channel: ReleaseChannel
    public let support: AboutSupport
    /// Whether "Download" may point at the public DMG for this edition.
    public let offersDownload: Bool

    public init(version: String, build: String, channel: ReleaseChannel, support: AboutSupport, offersDownload: Bool) {
        self.version = version
        self.build = build
        self.channel = channel
        self.support = support
        self.offersDownload = offersDownload
    }
}
