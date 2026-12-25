/// The island activity ids of Claude Usage, shared by its use cases.
public enum ClaudeUsageActivityID {
    public static let session = "claudeUsage.session"
    public static let alert = "claudeUsage.alert"
    public static let manual = "claudeUsage.manual"
    public static let all = [session, alert, manual]
}
