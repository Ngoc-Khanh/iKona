import SwiftUI

/// The island body's black tint: opaque by default, fading towards the bottom under the Clear and Glass
/// profiles. Compact adornments fill with it (`islandAdornmentTint`) so they match the body beside them.
struct IslandTint: Equatable {
    static let opaque = IslandTint(glass: 0)
    /// How far down the body, as a fraction of its height, the tint stays opaque black.
    static let opaqueEnd: CGFloat = 0.2

    /// How far the Clear or Glass profile applies, from 0 (opaque black) to 1.
    var glass: Double
    /// The body's height in units of the filled view's height. An adornment as tall as the compact row of
    /// a body with a peek row below sees only the top of the body's gradient.
    var reach: CGFloat = 1

    var gradient: LinearGradient {
        LinearGradient(stops: [
            .init(color: .black, location: Self.opaqueEnd),
            .init(color: .black.opacity(1 - 0.12 * glass), location: 0.47),
            .init(color: .black.opacity(1 - 0.70 * glass), location: 0.82),
            .init(color: .black.opacity(1 - 0.88 * glass), location: 1),
        ], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: reach))
    }
}

extension EnvironmentValues {
    /// The body's tint as seen from the compact adornment's row, set by the island surface on every frame.
    @Entry var islandAdornmentTint = IslandTint.opaque
}
