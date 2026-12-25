import AppKit
import IKonaDomain

/// Opens calls in the app that handles them, events in Calendar and the privacy pane in System Settings.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class NSWorkspaceCalendarOpener: CalendarOpener {
    public init() {}

    public func open(_ link: CalendarLink) async throws {
        guard let url = Self.url(for: link), NSWorkspace.shared.open(url) else { throw CalendarError.linkUnavailable }
    }

    static func url(for link: CalendarLink) -> URL? {
        switch link {
        case .call(let url): url
        case .event(let event): URL(string: "ical://ekevent/\(event.itemID)?method=show&options=more")
        case .privacySettings: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")
        }
    }
}
