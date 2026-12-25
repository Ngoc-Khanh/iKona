import ColorSync
import CoreGraphics
import Foundation

/// Reads the kind of Space each display shows, through private CoreGraphics space calls resolved at
/// runtime. When a symbol is missing every Space reads as an ordinary desktop.
@MainActor
final class CGSDisplaySpaces {
    /// The type `CGSSpaceGetType` reports for an app's full-screen Space, whether it holds one app
    /// (Entire Screen) or two (Split View). Ordinary desktops are type 0.
    static let fullScreenSpaceType: Int32 = 4

    private static let sharedDisplayName = "Main" as CFString

    private typealias MainConnectionID = @convention(c) () -> Int32
    private typealias ManagedDisplayGetCurrentSpace = @convention(c) (Int32, CFString) -> UInt64
    private typealias SpaceGetType = @convention(c) (Int32, UInt64) -> Int32

    private struct Functions {
        let connection: MainConnectionID
        let currentSpace: ManagedDisplayGetCurrentSpace
        let spaceType: SpaceGetType
    }

    private let functions: Functions?

    init() {
        if let connection = Self.symbol("CGSMainConnectionID", as: MainConnectionID.self),
           let currentSpace = Self.symbol("CGSManagedDisplayGetCurrentSpace", as: ManagedDisplayGetCurrentSpace.self),
           let spaceType = Self.symbol("CGSSpaceGetType", as: SpaceGetType.self) {
            functions = Functions(connection: connection, currentSpace: currentSpace, spaceType: spaceType)
        } else {
            functions = nil
        }
    }

    /// Whether `display` currently shows an app's full-screen Space.
    func showsFullScreenSpace(on display: CGDirectDisplayID) -> Bool {
        guard let functions, let uuid = CGDisplayCreateUUIDFromDisplayID(display)?.takeRetainedValue(),
              let uuidString = CFUUIDCreateString(nil, uuid)
        else { return false }
        let connection = functions.connection()
        // With "Displays have separate Spaces" off, every display shares the Spaces of the one named Main.
        var space = functions.currentSpace(connection, uuidString)
        if space == 0 { space = functions.currentSpace(connection, Self.sharedDisplayName) }
        guard space != 0 else { return false }
        return functions.spaceType(connection, space) == Self.fullScreenSpaceType
    }

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        // RTLD_DEFAULT: the symbols live in SkyLight, which AppKit already loads.
        guard let address = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { return nil }
        return unsafeBitCast(address, to: type)
    }
}
