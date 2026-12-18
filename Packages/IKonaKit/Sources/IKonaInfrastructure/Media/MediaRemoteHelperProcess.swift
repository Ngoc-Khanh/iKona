import Foundation

/// One run of the MediaRemote helper inside `/usr/bin/perl`.
///
/// MediaRemote answers only Apple-signed processes, so the helper dylib is loaded by perl (through
/// `DynaLoader`) instead of by iKona. It writes JSON lines to stdout and reads commands from stdin, and
/// exits when stdin closes, so it never outlives iKona.
final class MediaRemoteHelperProcess {
    private static let perlURL = URL(filePath: "/usr/bin/perl")
    private static let loaderScript = """
        use DynaLoader;
        my $handle = DynaLoader::dl_load_file($ARGV[0], 0) or die DynaLoader::dl_error();
        my $symbol = DynaLoader::dl_find_symbol($handle, "ikona_mediaremote_run") or die DynaLoader::dl_error();
        DynaLoader::dl_install_xsub("main::run", $symbol);
        run();
        """

    /// The decoded lines; finishes when the helper exits.
    let lines: AsyncStream<MediaRemoteLineDecoder.Line>
    private let process = Process()
    private let input: FileHandle

    init(helperURL: URL) throws {
        let inputPipe = Pipe()
        let outputPipe = Pipe()
        process.executableURL = Self.perlURL
        process.arguments = ["-e", Self.loaderScript, helperURL.path(percentEncoded: false)]
        process.standardInput = inputPipe
        process.standardOutput = outputPipe
        process.standardError = FileHandle.nullDevice
        input = inputPipe.fileHandleForWriting
        // A write after the helper died must fail with EPIPE instead of killing iKona with SIGPIPE.
        _ = fcntl(input.fileDescriptor, F_SETNOSIGPIPE, 1)
        lines = Self.decodedLines(from: outputPipe.fileHandleForReading)
        try process.run()
    }

    func send(_ line: String) throws {
        try input.write(contentsOf: Data((line + "\n").utf8))
    }

    func stop() {
        try? input.close()
        if process.isRunning { process.terminate() }
    }

    /// Splits stdout on newlines and decodes each line off the main actor (artwork lines are large).
    private nonisolated static func decodedLines(
        from handle: FileHandle
    ) -> AsyncStream<MediaRemoteLineDecoder.Line> {
        AsyncStream(bufferingPolicy: .bufferingNewest(8)) { continuation in
            let task = Task.detached {
                var decoder = MediaRemoteLineDecoder()
                var buffer = Data()
                do {
                    for try await byte in handle.bytes {
                        guard byte == UInt8(ascii: "\n") else {
                            buffer.append(byte)
                            continue
                        }
                        if let line = decoder.decode(buffer) { continuation.yield(line) }
                        buffer.removeAll(keepingCapacity: true)
                    }
                } catch {
                    // The pipe closed abnormally; ending the stream reports the exit either way.
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
