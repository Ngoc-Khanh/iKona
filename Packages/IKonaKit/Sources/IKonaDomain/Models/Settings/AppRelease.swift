import Foundation

/// One published release of iKona.
public struct AppRelease: Sendable, Equatable {
    public let version: AppVersion
    /// Whether the publisher marked it as a pre-release.
    public let isPrerelease: Bool
    /// The release page with its notes.
    public let pageURL: URL
    /// The DMG to download, when the release has one.
    public let downloadURL: URL?

    public init(version: AppVersion, isPrerelease: Bool, pageURL: URL, downloadURL: URL?) {
        self.version = version
        self.isPrerelease = isPrerelease
        self.pageURL = pageURL
        self.downloadURL = downloadURL
    }
}
