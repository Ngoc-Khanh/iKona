/// How close a limit is to being reached.
public enum ClaudeUsageLevel: Sendable, Equatable {
    case normal
    case elevated
    case critical
    case exhausted

    public init(used: Double) {
        switch used {
        case 1...: self = .exhausted
        case 0.90...: self = .critical
        case 0.75...: self = .elevated
        default: self = .normal
        }
    }
}
