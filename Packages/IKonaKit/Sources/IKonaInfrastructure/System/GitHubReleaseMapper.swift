import Foundation
import IKonaDomain

/// Turns the GitHub REST `releases` list into iKona releases. Drafts and tags that are not versions are left out.
nonisolated struct GitHubReleaseMapper: Sendable {
    nonisolated private struct Release: Decodable {
        let tagName: String
        let htmlURL: String
        let draft: Bool
        let prerelease: Bool
        let assets: [Asset]

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name", htmlURL = "html_url", draft, prerelease, assets
        }
    }

    nonisolated private struct Asset: Decodable {
        let name: String
        let downloadURL: String

        enum CodingKeys: String, CodingKey {
            case name, downloadURL = "browser_download_url"
        }
    }

    /// Throws `UpdateCheckError.invalidResponse` when the data is not a release list.
    func releases(from data: Data) throws -> [AppRelease] {
        let decoded: [Release]
        do {
            decoded = try JSONDecoder().decode([Release].self, from: data)
        } catch {
            throw UpdateCheckError.invalidResponse
        }
        return decoded.compactMap { release in
            guard !release.draft, let version = AppVersion(release.tagName),
                  let pageURL = githubURL(from: release.htmlURL) else { return nil }
            let diskImage = release.assets.first { $0.name.lowercased().hasSuffix(".dmg") }
            return AppRelease(
                version: version,
                isPrerelease: release.prerelease,
                pageURL: pageURL,
                downloadURL: diskImage.flatMap { githubURL(from: $0.downloadURL) }
            )
        }
    }

    private func githubURL(from value: String) -> URL? {
        guard let url = URL(string: value), url.scheme?.lowercased() == "https",
              url.host(percentEncoded: true)?.lowercased() == "github.com" else { return nil }
        return url
    }
}
