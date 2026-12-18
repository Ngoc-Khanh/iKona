/// How an audio output device is connected; decides its icon.
public enum AudioOutputTransport: Sendable, Equatable, Hashable {
    case builtIn
    case bluetooth
    case airPlay
    case usb
    /// HDMI or DisplayPort: a display's speakers.
    case display
    case other
}
