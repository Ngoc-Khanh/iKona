import CoreServices
import Foundation
import IKonaDomain

/// Reports when anything under `~/.claude/projects` changes. Only paths and modification times are
/// looked at, never contents.
public nonisolated struct FSEventsClaudeActivitySource: ClaudeActivitySource {
    private let directory: URL

    public init(directory: URL = .homeDirectory.appending(path: ".claude/projects")) {
        self.directory = directory
    }

    public func activity() async -> AsyncStream<Date> {
        let (stream, continuation) = AsyncStream.makeStream(of: Date.self, bufferingPolicy: .bufferingNewest(1))
        if let newest = Self.newestModification(in: directory) { continuation.yield(newest) }
        guard let watch = DirectoryWatch(path: directory.path(), onChange: { continuation.yield(Date()) }) else {
            continuation.finish()
            return stream
        }
        continuation.onTermination = { _ in watch.stop() }
        return stream
    }

    private static func newestModification(in directory: URL) -> Date? {
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        guard let files = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: keys) else {
            return nil
        }
        var newest: Date?
        while let file = files.nextObject() as? URL {
            guard let date = try? file.resourceValues(forKeys: Set(keys)).contentModificationDate else {
                continue
            }
            newest = max(date, newest ?? date)
        }
        return newest
    }
}

/// One FSEvents stream; `stop()` is called once, from the stream's termination.
private nonisolated final class DirectoryWatch: @unchecked Sendable {
    private final class Handler {
        let onChange: @Sendable () -> Void

        init(_ onChange: @escaping @Sendable () -> Void) {
            self.onChange = onChange
        }
    }

    private let stream: FSEventStreamRef

    init?(path: String, onChange: @escaping @Sendable () -> Void) {
        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passRetained(Handler(onChange)).toOpaque(),
            retain: nil,
            release: { info in
                guard let info else { return }
                Unmanaged<AnyObject>.fromOpaque(info).release()
            },
            copyDescription: nil
        )
        let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
            guard let info else { return }
            Unmanaged<Handler>.fromOpaque(info).takeUnretainedValue().onChange()
        }
        guard let stream = FSEventStreamCreate(
            nil, callback, &context, [path] as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 5,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagWatchRoot)
        ) else {
            if let info = context.info { Unmanaged<Handler>.fromOpaque(info).release() }
            return nil
        }
        self.stream = stream
        FSEventStreamSetDispatchQueue(stream, DispatchQueue(label: "dev.ngockhanh.iKona.claude-activity"))
        FSEventStreamStart(stream)
    }

    func stop() {
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }
}
