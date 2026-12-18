import CoreGraphics

/// Keeps the last few backdrop mask images, so opening the island again does not redraw its feather.
/// Expanded sizes change only with the screen, the layout or the appearance, so a handful is enough.
nonisolated struct IslandBackdropMaskCache<Image> {
    struct Key: Equatable {
        let mask: IslandBackdropMask
        let scale: CGFloat
    }

    private let capacity: Int
    /// Most recently used last.
    private var entries: [(key: Key, image: Image)] = []

    init(capacity: Int) { self.capacity = max(1, capacity) }

    mutating func image(for key: Key) -> Image? {
        guard let index = entries.firstIndex(where: { $0.key == key }) else { return nil }
        let entry = entries.remove(at: index)
        entries.append(entry)
        return entry.image
    }

    mutating func insert(_ image: Image, for key: Key) {
        entries.removeAll { $0.key == key }
        entries.append((key, image))
        if entries.count > capacity { entries.removeFirst(entries.count - capacity) }
    }
}
