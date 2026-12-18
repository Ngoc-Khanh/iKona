import AppKit
import IKonaDomain
import os

/// Opens the app through `NSWorkspace`, like a click on its Dock icon: a running app comes to the front
/// and shows its window again if it was closed; one that is not running launches.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class NSWorkspaceAppActivator: AppActivator {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Music")

    public init() {}

    public func activate(bundleID: String) async throws {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            Self.logger.error("No app for \(bundleID, privacy: .public)")
            throw MusicError.playerUnavailable
        }
        do {
            _ = try await NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        } catch {
            Self.logger.error("Opening \(bundleID, privacy: .public) failed: \(String(describing: error), privacy: .public)")
            throw MusicError.playerUnavailable
        }
    }
}
