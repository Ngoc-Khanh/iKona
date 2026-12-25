import AppKit
import IKonaDomain

/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class NSWorkspaceBatterySettingsOpener: BatterySettingsOpener {
    private static let pane = "x-apple.systempreferences:com.apple.Battery-Settings.extension"

    public init() {}

    public func open() async throws {
        guard let url = URL(string: Self.pane), NSWorkspace.shared.open(url) else {
            throw BatteryError.settingsUnavailable
        }
    }
}
