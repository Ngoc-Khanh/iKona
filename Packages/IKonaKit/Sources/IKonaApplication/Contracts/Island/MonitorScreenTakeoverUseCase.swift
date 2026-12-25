import IKonaDomain

/// Conceals the island while Mission Control or a full-screen app covers its screen, and brings it back
/// afterwards with the activities it had.
public protocol MonitorScreenTakeoverUseCase: UseCase<Void, Void> {}
