import IKonaDomain
import SwiftUI

/// Identifies a piece of compact and expanded content that the host draws once and moves between them.
public nonisolated struct IslandSharedElement: Hashable, Sendable {
    public let name: String

    public init(_ name: String) { self.name = name }
}

/// A place for a shared element in compact or expanded content. In the island it is clear space the host
/// draws the element over; without a host (previews, Settings) it draws `content` itself.
public struct IslandSharedElementSlot<Content: View>: View {
    private let element: IslandSharedElement
    private let mode: IslandMode
    private let size: CGSize
    private let cornerRadius: CGFloat
    private let content: Content
    @Environment(\.islandHostsSharedElements) private var isHosted

    public init(
        _ element: IslandSharedElement, in mode: IslandMode, size: CGSize, cornerRadius: CGFloat = 0,
        @ViewBuilder content: () -> Content
    ) {
        self.element = element
        self.mode = mode
        self.size = size
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        if isHosted {
            Color.clear
                .frame(width: size.width, height: size.height)
                .background {
                    GeometryReader { proxy in
                        Color.clear.preference(key: IslandSharedElementSlotsKey.self, value: frames(proxy))
                    }
                }
        } else {
            content
                .frame(width: size.width, height: size.height)
                .environment(\.islandSharedElementMode, mode)
                .environment(\.islandSharedElementSize, size)
                .environment(\.islandSharedElementCornerRadius, cornerRadius)
        }
    }

    private func frames(_ proxy: GeometryProxy) -> [IslandSharedElementSlotID: IslandSharedElementSlotFrame] {
        guard let layer = proxy.bounds(of: .named(IslandSharedElementSlotFrame.layerSpace)) else { return [:] }
        let frame = IslandSharedElementSlotFrame.centred(slot: proxy.size, layer: layer)
        return [.init(element: element, mode: mode): .init(frame: frame, cornerRadius: cornerRadius)]
    }
}

/// Collects the slots of both content layers.
struct IslandSharedElementSlotsKey: PreferenceKey {
    static let defaultValue: [IslandSharedElementSlotID: IslandSharedElementSlotFrame] = [:]

    static func reduce(
        value: inout [IslandSharedElementSlotID: IslandSharedElementSlotFrame],
        nextValue: () -> [IslandSharedElementSlotID: IslandSharedElementSlotFrame]
    ) {
        value.merge(nextValue()) { _, new in new }
    }
}

public extension EnvironmentValues {
    /// The mode of the slot a shared element sits in.
    @Entry var islandSharedElementMode = IslandMode.compact
    @Entry var islandSharedElementSize = CGSize.zero
    @Entry var islandSharedElementCornerRadius: CGFloat = 0
    /// Whether the island is on a screen with a notch, so compact content can hug it.
    @Entry var islandHasNotch = true
}

extension EnvironmentValues {
    @Entry var islandHostsSharedElements = false
}

#if DEBUG
#Preview("Shared element slot — no host") {
    IslandSharedElementSlot(IslandSharedElement("demo"), in: .compact, size: CGSize(width: 20, height: 20)) {
        Circle().fill(.white)
    }
    .padding()
    .background(.black)
}
#endif
