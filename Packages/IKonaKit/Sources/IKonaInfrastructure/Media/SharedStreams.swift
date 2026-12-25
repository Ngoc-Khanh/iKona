/// Lets several readers share one source per key, which runs only while someone reads it.
actor SharedStreams<Key: Hashable & Sendable, Element: Sendable> {
    private struct Source {
        let id: Int
        var continuations: [Int: AsyncStream<Element>.Continuation] = [:]
        var reading: Task<Void, Never>?
    }

    private let makeSource: @Sendable (Key) -> AsyncStream<Element>
    private var sources: [Key: Source] = [:]
    private var nextID = 0

    init(makeSource: @escaping @Sendable (Key) -> AsyncStream<Element>) {
        self.makeSource = makeSource
    }

    /// The elements from now on. A slow reader gets only the newest one.
    func stream(for key: Key) -> AsyncStream<Element> {
        let (stream, continuation) = AsyncStream.makeStream(of: Element.self, bufferingPolicy: .bufferingNewest(1))
        let readerID = makeID()
        let source = sources[key] ?? start(key)
        sources[key] = source
        sources[key]?.continuations[readerID] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.remove(readerID, from: key, sourceID: source.id) }
        }
        return stream
    }

    private func start(_ key: Key) -> Source {
        let id = makeID()
        let elements = makeSource(key)
        var source = Source(id: id)
        source.reading = Task { [weak self] in
            for await element in elements { await self?.send(element, for: key, sourceID: id) }
            await self?.finish(key, sourceID: id)
        }
        return source
    }

    private func send(_ element: Element, for key: Key, sourceID: Int) {
        guard let source = sources[key], source.id == sourceID else { return }
        source.continuations.values.forEach { $0.yield(element) }
    }

    /// The source ended by itself. The next reader starts it again.
    private func finish(_ key: Key, sourceID: Int) {
        guard let source = sources[key], source.id == sourceID else { return }
        sources[key] = nil
        source.continuations.values.forEach { $0.finish() }
    }

    private func remove(_ readerID: Int, from key: Key, sourceID: Int) {
        guard sources[key]?.id == sourceID else { return }
        sources[key]?.continuations[readerID] = nil
        guard sources[key]?.continuations.isEmpty == true else { return }
        sources.removeValue(forKey: key)?.reading?.cancel()
    }

    private func makeID() -> Int {
        defer { nextID += 1 }
        return nextID
    }
}
