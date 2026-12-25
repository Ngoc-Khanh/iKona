import AppKit
import IKonaDomain
import os

/// Opens a new instance of the app bundle, then terminates this one.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class NSWorkspaceAppRelauncher: AppRelauncher {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Settings")

    public init() {}

    public func relaunch() async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        do {
            _ = try await NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration)
        } catch {
            Self.logger.error("Relaunching failed: \(String(describing: error), privacy: .public)")
            throw AppSettingsError.relaunchFailed
        }
        NSApplication.shared.terminate(nil)
    }
}
