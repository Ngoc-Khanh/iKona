import Foundation
import IKonaDomain
import os

/// Reads iKona's public releases from the GitHub REST API, without a token. Called only when the user
/// presses Check for Updates.
nonisolated public struct GitHubReleaseSource: ReleaseSource {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Settings")
    private static let endpoint = URL(string: "https://api.github.com/repos/Ngoc-Khanh/iKona/releases?per_page=20")
    private static let timeout = Duration.seconds(15)

    private let session: URLSession
    private let mapper = GitHubReleaseMapper()

    public init(session: URLSession = .shared) { self.session = session }

    public func releases() async throws -> [AppRelease] {
        guard let endpoint = Self.endpoint else { throw UpdateCheckError.invalidResponse }
        var request = URLRequest(url: endpoint, timeoutInterval: TimeInterval(Self.timeout.components.seconds))
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            if Task.isCancelled { throw CancellationError() }
            Self.logger.error("Fetching releases failed: \(String(describing: error), privacy: .public)")
            throw UpdateCheckError.networkUnavailable
        }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            Self.logger.error("Fetching releases answered HTTP \(status, privacy: .public)")
            throw UpdateCheckError.invalidResponse
        }
        return try mapper.releases(from: data)
    }
}
