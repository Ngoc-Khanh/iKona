import Foundation
@testable import IKonaInfrastructure
import Testing

@Suite("MediaRemoteHelperLocator")
struct MediaRemoteHelperLocatorTests {
    private func makeFrameworksDirectory(containing relativePath: String?) throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if let relativePath {
            let file = directory.appending(path: relativePath)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try Data().write(to: file)
        }
        return directory
    }

    @Test("finds the helper embedded as a framework or a plain dylib", arguments: MediaRemoteHelperLocator.candidatePaths)
    func findsHelper(relativePath: String) throws {
        let directory = try makeFrameworksDirectory(containing: relativePath)
        defer { try? FileManager.default.removeItem(at: directory) }
        let found = try #require(MediaRemoteHelperLocator.helperURL(in: directory))
        #expect(found.lastPathComponent == URL(filePath: relativePath).lastPathComponent)
    }

    @Test("a missing helper or frameworks folder gives nil")
    func missing() throws {
        let directory = try makeFrameworksDirectory(containing: nil)
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(MediaRemoteHelperLocator.helperURL(in: directory) == nil)
        #expect(MediaRemoteHelperLocator.helperURL(in: nil) == nil)
    }
}
