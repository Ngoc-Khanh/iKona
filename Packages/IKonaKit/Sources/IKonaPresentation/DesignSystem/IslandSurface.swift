import SwiftUI

/// One animation sample drives the content clip, tint, rim and native backdrop.
struct IslandSurface<Outline: Shape, Adornment: View, Content: View>: View, Animatable {
    var outline: Outline
    var width: CGFloat
    var height: CGFloat
    let compactWidth: CGFloat
    /// The compact row's height, which the adornment is drawn over.
    let compactHeight: CGFloat
    var horizontalScale: CGFloat
    var verticalScale: CGFloat
    var centerOffset: CGFloat
    var expansion: Double
    /// Compact content's share, below the notch, of the Clear or Glass profile; see `IslandViewModel.cardTranslucency`.
    var cardTranslucency: Double
    let showsLiquidGlass: Bool
    let onBackdropFrameChange: (IslandSurfaceSample) -> Void
    var monitorPresentationRevision: UInt64 = 0
    var interactiveCompactWidth: CGFloat?
    var isExpandedMonitor = false
    /// How far the aside droplet sits inside the frame's right edge.
    var asideInset: CGFloat = 0
    /// Non-nil while the aside droplet is out: makes it clickable.
    var onAsideClick: (() -> Void)?
    /// Scales the outline and content together, apart from the size, so a pull does not cut a running size change short.
    @Environment(\.islandPullStretch) private var pullStretch
    @ViewBuilder let adornment: Adornment
    @ViewBuilder let content: Content

    var animatableData: AnimatableValues<
        Outline.AnimatableData, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Double, Double
    > {
        get {
            .init(outline.animatableData, width, height, horizontalScale, verticalScale, centerOffset, expansion,
                  cardTranslucency)
        }
        set {
            (outline.animatableData, width, height, horizontalScale, verticalScale, centerOffset, expansion,
             cardTranslucency) = newValue.value
        }
    }

    var body: some View {
        let surfaceWidth = max(0, width)
        let surfaceHeight = max(0, height)
        let verticalScale = surfaceHeight > 0 ? verticalScale * (1 + pullStretch / surfaceHeight) : verticalScale
        let boundedHorizontalScale = IslandCompactExtent.limitedHorizontalScale(
            horizontalScale, bodyWidth: surfaceWidth, centerOffset: centerOffset, compactWidth: compactWidth
        )
        let offset = centerOffset * boundedHorizontalScale
        let transform = CGAffineTransform(a: boundedHorizontalScale, b: 0, c: 0, d: verticalScale,
                                          tx: offset - surfaceWidth * boundedHorizontalScale / 2, ty: 0)
        let bounds = CGRect(x: 0, y: 0, width: surfaceWidth, height: surfaceHeight)
        let progress = min(max(expansion, 0), 1)
        // The backdrop and glass tint follow whichever is further along: expanding or a card below the notch.
        let translucency = max(progress, min(max(cardTranslucency, 0), 1))
        let adornmentTint = IslandTint(
            glass: showsLiquidGlass ? translucency : 0, reach: compactHeight > 0 ? surfaceHeight / compactHeight : 1
        )
        let hitRegion = interactiveCompactWidth.map { width in
            Self.compactHitRegion(outline: outline, bounds: bounds, transform: transform,
                                  rowWidth: width, rowHeight: compactHeight)
        }
        let sample = IslandSurfaceSample(
            body: bounds.applying(transform), opacity: translucency, monitorPresentationRevision: monitorPresentationRevision,
            compactHitRegion: hitRegion, expandedMonitorOutline: isExpandedMonitor
                ? outline.path(in: bounds).applying(transform).cgPath : nil,
            asideHitRect: onAsideClick.map { _ in
                Self.asideHitRect(surfaceWidth: surfaceWidth, rowHeight: compactHeight, inset: asideInset,
                                  transform: transform)
            }
        )
        content
            .environment(\.islandSurfaceTransform, IslandSurfaceTransform(
                horizontalScale: boundedHorizontalScale, verticalScale: verticalScale, centerOffset: centerOffset
            ))
            .frame(width: surfaceWidth, height: surfaceHeight, alignment: .top)
            .clipShape(outline)
            .background(IslandBackground(
                outline: outline, progress: progress, translucency: translucency, showsLiquidGlass: showsLiquidGlass
            ))
            .background(alignment: .top) {
                adornment.frame(width: surfaceWidth, height: surfaceHeight, alignment: .top)
                    .environment(\.islandAdornmentTint, adornmentTint)
                    // A translucent adornment would darken the body where it reaches under it.
                    .mask { AdornmentMask(outline: outline, cutsOutline: adornmentTint.glass > 0) }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .overlay(alignment: .top) {
                if let onAsideClick {
                    let droplet = Self.asideHitRect(surfaceWidth: surfaceWidth, rowHeight: compactHeight, inset: asideInset,
                                                    transform: .identity)
                    Button(action: onAsideClick) { Color.clear.contentShape(Circle()) }
                        .buttonStyle(.plain)
                        .frame(width: droplet.width, height: droplet.height)
                        .offset(x: droplet.midX - surfaceWidth / 2, y: droplet.minY)
                        .accessibilityLabel(Text("Close alert", bundle: .module))
                }
            }
            .scaleEffect(x: boundedHorizontalScale, y: verticalScale, anchor: .top)
            // Extra room on one side grows away from the notch's center.
            .offset(x: offset)
            .onChange(of: sample, initial: true) { _, sample in onBackdropFrameChange(sample) }
    }

    static func compactHitRegion(
        outline: Outline, bounds: CGRect, transform: CGAffineTransform, rowWidth: CGFloat, rowHeight: CGFloat
    ) -> IslandSurfaceSample.CompactHitRegion {
        let width = min(rowWidth, bounds.width)
        let row = CGRect(x: bounds.midX - width / 2, y: bounds.minY, width: width, height: min(rowHeight, bounds.height))
        return .init(row: row.applying(transform), outline: outline.path(in: bounds).applying(transform).cgPath)
    }

    static func asideHitRect(surfaceWidth: CGFloat, rowHeight: CGFloat, inset: CGFloat,
                             transform: CGAffineTransform) -> CGRect {
        let scale = IslandDropletFit.scale(rowHeight: rowHeight)
        let radius = IslandDroplet.restingRadius * scale
        return CGRect(x: surfaceWidth + IslandDroplet.restingCenterOffset * scale - inset - radius,
                      y: rowHeight / 2 - radius, width: radius * 2, height: radius * 2)
            .applying(transform)
    }
}

/// Visual and interactive bounds from the same animation sample, in panel-top coordinates (y down).
public struct IslandSurfaceSample: Equatable {
    public let body: CGRect
    public let opacity: Double
    public let monitorPresentationRevision: UInt64
    public let compactHitRegion: CompactHitRegion?
    public let expandedMonitorOutline: CGPath?
    /// The aside droplet's square: clicks only, no hover.
    public let asideHitRect: CGRect?

    public struct CompactHitRegion: Equatable {
        public let row: CGRect
        public let outline: CGPath
    }
}

struct IslandSurfaceTransform {
    var horizontalScale: CGFloat = 1
    var verticalScale: CGFloat = 1
    var centerOffset: CGFloat = 0
}

extension EnvironmentValues {
    @Entry var islandSurfaceTransform = IslandSurfaceTransform()
    /// How much taller a pull makes the island now.
    @Entry var islandPullStretch: CGFloat = 0
}

/// Everything around the body, generously past the adornment's frame; without the body when `cutsOutline`.
private struct AdornmentMask<Outline: Shape>: View {
    /// Far enough for any adornment drawn beside or below the compact island.
    private static var reach: CGFloat { 200 }

    let outline: Outline
    let cutsOutline: Bool

    var body: some View {
        ZStack {
            Rectangle().padding(-Self.reach)
            if cutsOutline {
                outline.fill(.black).blendMode(.destinationOut)
                // Keeps the body edge's antialiased pixels where the tint is still opaque, so the curved top
                // leaves no light seam; lower down, overlapping translucent edges would draw a dark line.
                // A vertical gradient as the stroke's style also reaches the top ears past the frame's sides.
                outline.stroke(LinearGradient(stops: [
                    .init(color: .black, location: IslandTint.opaqueEnd), .init(color: .clear, location: 0.47),
                ], startPoint: .top, endPoint: .bottom), lineWidth: 1)
            }
        }
        .compositingGroup()
    }
}

#Preview {
    IslandSurface(outline: IslandShape(topCornerRadius: 16, bottomCornerRadius: 32),
                  width: 380, height: 178, compactWidth: 296, compactHeight: 38, horizontalScale: 1, verticalScale: 1,
                  centerOffset: 0, expansion: 1, cardTranslucency: 0, showsLiquidGlass: true,
                  onBackdropFrameChange: { _ in }, adornment: { EmptyView() }) {
        Color.clear
    }
}
