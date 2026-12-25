import SwiftUI

/// Filters the end of the compact body and a droplet badge together; their overlap forms the liquid neck.
/// The badge's content sits on the circle and fades with `symbolOpacity`.
struct IslandDropletMask<Badge: View>: View {
    private static var canvasSize: CGSize { CGSize(width: 112, height: 80) }

    let edge: HorizontalEdge
    let droplet: IslandDroplet
    /// A chained badge uses a circle tangent to its origin, not a second island edge.
    private let anchorRadius: CGFloat?
    private let badge: Badge
    @Environment(\.islandDropletFit) private var fit

    init(edge: HorizontalEdge, droplet: IslandDroplet, anchorRadius: CGFloat? = nil, @ViewBuilder badge: () -> Badge) {
        self.edge = edge
        self.droplet = droplet
        self.anchorRadius = anchorRadius
        self.badge = badge()
    }

    var body: some View {
        let direction: CGFloat = edge == .leading ? -1 : 1
        let center = droplet.center * IslandDroplet.maskScale
        let radius = min(droplet.radius * IslandDroplet.maskScale, fit.maximumRadius)
        Canvas { context, size in
            guard droplet.maskOpacity > 0 else { return }
            context.opacity = droplet.maskOpacity
            context.drawLayer { mask in
                mask.addFilter(.alphaThreshold(min: 0.5, color: .black))
                mask.drawLayer { filtered in
                    filtered.addFilter(.blur(radius: 4.5 * fit.scale))
                    filtered.drawLayer { shapes in
                        shapes.translateBy(x: size.width / 2, y: size.height / 2)
                        shapes.scaleBy(x: direction * fit.scale, y: fit.scale)
                        if let anchorRadius {
                            if droplet.neck > 0 || center - radius < 0 {
                                let diameter = 2 * anchorRadius
                                let anchor = CGRect(x: -diameter, y: -anchorRadius, width: diameter, height: diameter)
                                shapes.fill(Path(ellipseIn: anchor), with: .color(.black))
                            }
                        } else {
                            let share = fit.anchorShare(neck: droplet.neck)
                            let anchor = CGRect(x: -32 * share, y: -18 * share, width: 32 * share, height: 36 * share)
                            shapes.fill(Path(ellipseIn: anchor), with: .color(.black))
                        }
                        let bounds = CGRect(x: center - radius, y: -radius, width: radius * 2, height: radius * 2)
                        shapes.fill(Path(ellipseIn: bounds), with: .color(.black))
                        // The filter rounds this bar into a sticky neck while the badge comes out or goes in.
                        if droplet.neck > 0, center > 0 {
                            let bridge = CGRect(x: -6, y: -droplet.neck / 2, width: center + 6, height: droplet.neck)
                            shapes.fill(Path(roundedRect: bridge, cornerRadius: droplet.neck / 2), with: .color(.black))
                        }
                    }
                }
            }
        }
        .frame(width: Self.canvasSize.width, height: Self.canvasSize.height)
        .overlay {
            if droplet.symbolOpacity > 0 {
                badge
                    .opacity(droplet.symbolOpacity)
                    .scaleEffect(fit.scale)
                    .offset(x: direction * center * fit.scale)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
