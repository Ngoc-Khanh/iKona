public enum AudioOutputError: Error, Sendable, Equatable {
    /// No output device has this identifier any more.
    case deviceNotFound(id: String)
    /// The volume lies outside `AudioOutput.volumeRange`.
    case volumeOutOfRange
    /// The current device has no adjustable volume.
    case volumeUnavailable
    /// The system refused the change.
    case changeFailed
}
