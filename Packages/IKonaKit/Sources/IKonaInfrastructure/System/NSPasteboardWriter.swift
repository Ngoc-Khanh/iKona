import AppKit
import IKonaDomain

/// Writes plain text to the general pasteboard.
///
/// Marked `@MainActor` explicitly: conforming to the `Sendable` port would otherwise make it
/// nonisolated despite the target's default isolation.
@MainActor
public final class NSPasteboardWriter: IKonaDomain.Pasteboard {
    public init() {}

    public func copy(_ text: String) async {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
