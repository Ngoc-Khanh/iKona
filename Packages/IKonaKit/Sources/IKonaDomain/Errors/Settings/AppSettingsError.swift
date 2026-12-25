public enum AppSettingsError: Error, Sendable, Equatable {
    /// The system refused to register or unregister the login item.
    case loginItemUpdateFailed
    /// A new instance of the app could not be started; the current one keeps running.
    case relaunchFailed
}
