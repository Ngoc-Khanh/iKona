import Foundation

/// The fixed addresses the About pane links to. Optional so no force unwrap is needed; a `nil` row is hidden.
public enum AboutLinks {
    private static let repository = "https://github.com/Ngoc-Khanh/iKona"

    public static let source = URL(string: repository)
    public static let changelog = URL(string: "\(repository)/blob/main/CHANGELOG.md")
    public static let reportBug = URL(string: "\(repository)/issues/new")
    public static let author = URL(string: "https://github.com/Ngoc-Khanh")
    public static let email = URL(string: "mailto:me@ngockhanh.dev")
    public static let koFi = URL(string: "https://ko-fi.com/ngockhanhkrug")

    /// The Vietnamese guide when the app speaks Vietnamese, the English one otherwise.
    public static func installGuide(languageCode: String?) -> URL? {
        let file = languageCode == "vi" ? "INSTALL.vi.md" : "INSTALL.md"
        return URL(string: "\(repository)/blob/main/docs/\(file)")
    }
}
