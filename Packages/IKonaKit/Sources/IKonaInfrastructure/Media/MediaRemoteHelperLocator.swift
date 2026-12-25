import Foundation

/// Finds the embedded `IKonaMediaRemoteHelper` binary. Xcode embeds a package's dynamic library product
/// as a framework, but a plain dylib is accepted too.
nonisolated enum MediaRemoteHelperLocator {
    static let candidatePaths = [
        "IKonaMediaRemoteHelper.framework/Versions/A/IKonaMediaRemoteHelper",
        "IKonaMediaRemoteHelper.framework/IKonaMediaRemoteHelper",
        "libIKonaMediaRemoteHelper.dylib",
    ]

    /// The first candidate that exists in `frameworksURL`; `nil` when the helper is not embedded.
    static func helperURL(in frameworksURL: URL?, fileManager: FileManager = .default) -> URL? {
        guard let frameworksURL else { return nil }
        return candidatePaths
            .map { frameworksURL.appending(path: $0) }
            .first { fileManager.fileExists(atPath: $0.path(percentEncoded: false)) }
    }
}
