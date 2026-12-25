/// Keeps the music activity on the island while something plays. Runs until cancelled or until the
/// now-playing source ends.
public protocol MonitorNowPlayingUseCase: UseCase<Void, Void> {}
