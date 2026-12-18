/// What the About pane shows under "support": a donation link, or a message already localized by the edition.
public enum AboutSupport: Sendable, Equatable {
    case donate
    case message(String)
}
