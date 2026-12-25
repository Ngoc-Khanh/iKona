/// Which releases a build is told about: `beta` builds hear about betas and final releases,
/// `stable` builds only about final releases. Read from the Info.plist key `IKonaReleaseChannel`.
public enum ReleaseChannel: String, Sendable, Equatable {
    case stable
    case beta
}
