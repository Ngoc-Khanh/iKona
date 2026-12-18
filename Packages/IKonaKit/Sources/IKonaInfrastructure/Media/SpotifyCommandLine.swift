import AppKit
import IKonaDomain
import Synchronization

/// Spotify's own command-line tool, `Contents/MacOS/spotify_cli` in the app bundle: the only way to repeat
/// a single track, which Spotify's scripting dictionary cannot do. Commands that need Spotify Premium fail
/// with a non-zero exit status.
nonisolated enum SpotifyCommandLine {
    private static let timeout: Duration = .seconds(3)

    static func arguments(for mode: RepeatMode) -> [String] {
        switch mode {
        case .off: ["repeat", "off"]
        case .all: ["repeat", "context"]
        case .one: ["repeat", "track"]
        }
    }

    /// The tool inside the running Spotify; `nil` while Spotify is not running or is too old to have it.
    static func executableURL() -> URL? {
        let bundleID = ScriptablePlayer.spotify.bundleID
        guard let bundleURL = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .first?.bundleURL
        else { return nil }
        let url = bundleURL.appending(path: "Contents/MacOS/spotify_cli")
        return FileManager.default.isExecutableFile(atPath: url.path(percentEncoded: false)) ? url : nil
    }

    /// Runs the tool and waits for it, stopping it after `timeout`. Throws `MusicError.commandFailed` unless
    /// it exits with status zero.
    @concurrent
    static func run(_ executableURL: URL, arguments: [String]) async throws {
        let process = Process()
        process.executableURL = executableURL
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let exited = ExitFlag()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            process.terminationHandler = { process in
                exited.isSet.withLock { $0 = true }
                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: MusicError.commandFailed)
                }
            }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(throwing: MusicError.commandFailed)
                return
            }
            let processID = process.processIdentifier
            Task {
                try? await Task.sleep(for: timeout)
                // Only while it still runs, so a reused process ID is never signalled.
                if !exited.isSet.withLock({ $0 }) { kill(processID, SIGTERM) }
            }
        }
    }

    private final class ExitFlag: Sendable {
        let isSet = Mutex(false)
    }
}
