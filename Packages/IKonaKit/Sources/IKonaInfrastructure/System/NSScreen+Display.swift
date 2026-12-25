import AppKit
import ColorSync
import IKonaDomain

extension NSScreen {
    /// The number that identifies the display until it is unplugged.
    var displayID: CGDirectDisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }

    /// The display's UUID, the same each time it is plugged in, and its name.
    var connectedDisplay: ConnectedDisplay? {
        guard let displayID, let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue(),
              let id = CFUUIDCreateString(nil, uuid) else { return nil }
        return ConnectedDisplay(id: id as String, name: Self.displayName(localizedName, size: frame.size))
    }

    /// The name the system gives, or the size of a display that reports none, such as one behind some adapters.
    static func displayName(_ name: String, size: CGSize) -> String {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "\(Int(size.width)) × \(Int(size.height))" : name
    }
}
