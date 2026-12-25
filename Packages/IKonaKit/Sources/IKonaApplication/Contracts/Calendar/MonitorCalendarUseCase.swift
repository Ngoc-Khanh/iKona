/// Announces events on the island until the task is cancelled: the next one while the island is free, and
/// an alert shortly before each.
public protocol MonitorCalendarUseCase: UseCase<Void, Void> {}
