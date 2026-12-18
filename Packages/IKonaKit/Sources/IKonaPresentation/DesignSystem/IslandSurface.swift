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
    let onBackdropFrameChange: (CGRect, Double) -> Void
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
        let boundedHorizontalScale = IslandCompactExtent.limitedHorizontalScale(
            horizontalScale, bodyWidth: surfaceWidth, centerOffset: centerOffset, compactWidth: compactWidth
        )
        let renderedWidth = surfaceWidth * boundedHorizontalScale
        let offset = centerOffset * boundedHorizontalScale
        let frame = CGRect(x: offset - renderedWidth / 2, y: 0,
                           width: renderedWidth, height: surfaceHeight * verticalScale)
        let progress = min(max(expansion, 0), 1)
        // The backdrop and glass tint follow whichever is further along: expanding or a card below the notch.
        let translucency = max(progress, min(max(cardTranslucency, 0), 1))
        let adornmentTint = IslandTint(
            glass: showsLiquidGlass ? translucency : 0, reach: compactHeight > 0 ? surfaceHeight / compactHeight : 1
        )
        content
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
            .scaleEffect(x: boundedHorizontalScale, y: verticalScale, anchor: .top)
            // Extra room on one side grows away from the notch's center.
            .offset(x: offset)
            .onChange(of: frame, initial: true) { _, _ in onBackdropFrameChange(frame, translucency) }
            .onChange(of: translucency) { _, _ in onBackdropFrameChange(frame, translucency) }
    }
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
                  onBackdropFrameChange: { _, _ in }, adornment: { EmptyView() }) {
        Color.clear
    }
}
