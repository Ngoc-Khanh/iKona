import CoreGraphics

extension WindowServerWindows {
    /// The windows on screen now, in every Space currently shown.
    static func onScreen() -> WindowServerWindows {
        let infos = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]
        return WindowServerWindows(infos: infos ?? [])
    }

    /// The bounds of every active display, in window-server coordinates.
    static func activeDisplayBounds() -> [CGRect] {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &displays, &count) == .success else { return [] }
        return displays.prefix(Int(count)).map(CGDisplayBounds)
    }
}
