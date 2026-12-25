import Foundation

/// A window-server space that the system draws above the lock screen, built from private CoreGraphics
/// space calls resolved at runtime. When a symbol is missing the space is unavailable and nothing is
/// added to it. One space holds every iKona window shown there; the Composition Root shares it.
///
/// A window moved here also leaves its desktop spaces: while it stays in one, the system zooms and
/// slides it with the wallpaper as the lock screen comes in. Removing it puts it back in them.
@MainActor
public final class CGSLockScreenSpace {
    /// The absolute level of a space shown above the lock screen.
    static let absoluteLevel: Int32 = 400

    private typealias MainConnectionID = @convention(c) () -> Int32
    private typealias SpaceCreate = @convention(c) (Int32, Int32, CFDictionary?) -> UInt64
    private typealias SpaceSetAbsoluteLevel = @convention(c) (Int32, UInt64, Int32) -> Int32
    private typealias ShowSpaces = @convention(c) (Int32, CFArray) -> Void
    private typealias MoveWindows = @convention(c) (Int32, CFArray, CFArray) -> Void
    private typealias CopySpacesForWindows = @convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?

    /// Asks `CGSCopySpacesForWindows` for every kind of space, the system's own included.
    private static let allSpacesMask: Int32 = 0xFFFF

    private struct Functions {
        let connection: MainConnectionID
        let create: SpaceCreate
        let setLevel: SpaceSetAbsoluteLevel
        let show: ShowSpaces
        let add: MoveWindows
        let remove: MoveWindows
        let copySpaces: CopySpacesForWindows
    }

    private let functions: Functions?
    private var space: UInt64?
    /// The desktop spaces each window left when it moved here, keyed by window number.
    private var desktopSpaces: [Int: [UInt64]] = [:]

    public init() {
        if let connection = Self.symbol("CGSMainConnectionID", as: MainConnectionID.self),
           let create = Self.symbol("CGSSpaceCreate", as: SpaceCreate.self),
           let setLevel = Self.symbol("CGSSpaceSetAbsoluteLevel", as: SpaceSetAbsoluteLevel.self),
           let show = Self.symbol("CGSShowSpaces", as: ShowSpaces.self),
           let add = Self.symbol("CGSAddWindowsToSpaces", as: MoveWindows.self),
           let remove = Self.symbol("CGSRemoveWindowsFromSpaces", as: MoveWindows.self),
           let copySpaces = Self.symbol("CGSCopySpacesForWindows", as: CopySpacesForWindows.self) {
            functions = Functions(
                connection: connection, create: create, setLevel: setLevel, show: show,
                add: add, remove: remove, copySpaces: copySpaces
            )
        } else {
            functions = nil
        }
    }

    /// Moves the window into the space, creating the space on first use, and takes it off its desktop
    /// spaces. Returns `false` when unavailable.
    public func add(windowNumber: Int) -> Bool {
        guard windowNumber > 0, let functions, let space = makeSpace(functions) else { return false }
        let connection = functions.connection()
        let window = [windowNumber] as CFArray
        let desktop = spaces(of: window, functions: functions).filter { $0 != space }
        functions.add(connection, window, [space] as CFArray)
        if !desktop.isEmpty {
            functions.remove(connection, window, desktop as CFArray)
            desktopSpaces[windowNumber] = desktop
        }
        return true
    }

    /// Returns the window to the desktop spaces it left, then takes it out of the space.
    public func remove(windowNumber: Int) {
        guard windowNumber > 0, let functions, let space else { return }
        let connection = functions.connection()
        let window = [windowNumber] as CFArray
        if let desktop = desktopSpaces.removeValue(forKey: windowNumber) {
            functions.add(connection, window, desktop as CFArray)
        }
        functions.remove(connection, window, [space] as CFArray)
    }

    private func spaces(of window: CFArray, functions: Functions) -> [UInt64] {
        let copied = functions.copySpaces(functions.connection(), Self.allSpacesMask, window)?.takeRetainedValue()
        return (copied as? [NSNumber])?.map(\.uint64Value) ?? []
    }

    private func makeSpace(_ functions: Functions) -> UInt64? {
        if let space { return space }
        let connection = functions.connection()
        let created = functions.create(connection, 1, nil)
        guard created != 0 else { return nil }
        _ = functions.setLevel(connection, created, Self.absoluteLevel)
        functions.show(connection, [created] as CFArray)
        space = created
        return created
    }

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        // RTLD_DEFAULT: the symbols live in SkyLight, which AppKit already loads.
        guard let address = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return unsafeBitCast(address, to: type)
    }
}
