import Foundation

/// Cuts a byte stream that arrives in arbitrary chunks into complete UTF-8 lines.
nonisolated struct LineSplitter {
    private var pending = Data()

    /// The lines completed by `chunk`, without their newlines; an unfinished line waits for the next chunk.
    mutating func append(_ chunk: Data) -> [String] {
        pending.append(chunk)
        var lines: [String] = []
        while let newline = pending.firstIndex(of: UInt8(ascii: "\n")) {
            lines.append(String(decoding: pending[pending.startIndex..<newline], as: UTF8.self))
            pending.removeSubrange(pending.startIndex...newline)
        }
        return lines
    }
}
