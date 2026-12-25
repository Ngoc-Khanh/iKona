import CoreGraphics
import Foundation

/// The on-screen windows reported by `CGWindowListCopyWindowInfo`, reduced to what the screen takeover
/// rules read. Bounds are in window-server coordinates (origin top-left of the primary display), the
/// same space as `CGDisplayBounds`.
nonisolated struct WindowServerWindows: Equatable {
    struct Window: Equatable {
        let ownerPID: pid_t
        let layer: Int
        let bounds: CGRect
    }

    /// The layer of ordinary app windows.
    static let normalLayer = 0
    /// The Dock's layer, which also holds the overlay it draws while Mission Control is open.
    static let dockLayer = 20

    let windows: [Window]

    init(windows: [Window]) { self.windows = windows }

    /// Parses window dictionaries, skipping any without an owner, layer or bounds.
    init(infos: [[String: Any]]) {
        windows = infos.compactMap { info in
            guard let pid = info[kCGWindowOwnerPID as String] as? Int,
                  let layer = info[kCGWindowLayer as String] as? Int,
                  let boundsInfo = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsInfo as CFDictionary)
            else { return nil }
            return Window(ownerPID: pid_t(pid), layer: layer, bounds: bounds)
        }
    }

    /// Whether the Dock covers one of `displays` with its Mission Control overlay. The Dock's own strip
    /// shares its layer but never covers a whole display.
    func showsMissionControlOverlay(dockPID: pid_t, displays: [CGRect]) -> Bool {
        windows.contains { window in
            window.ownerPID == dockPID && window.layer == Self.dockLayer
                && displays.contains { Self.covers(window.bounds, $0) }
        }
    }

    /// Whether one app window spans the whole width of `display`, as in an Entire Screen full-screen Space.
    /// Each window of a Split View spans only part of it.
    func hasWindowSpanning(_ display: CGRect) -> Bool {
        windows.contains { window in
            window.layer == Self.normalLayer
                && display.contains(CGPoint(x: window.bounds.midX, y: window.bounds.midY))
                && window.bounds.width >= display.width - Self.tolerance
        }
    }

    private static let tolerance: CGFloat = 1

    private static func covers(_ bounds: CGRect, _ display: CGRect) -> Bool {
        bounds.insetBy(dx: -tolerance, dy: -tolerance).contains(display)
    }
}
