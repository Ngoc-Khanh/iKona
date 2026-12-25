/// Drives the island from the pointer: resting on the compact island expands it after the preferred
/// delay (when hover expansion is on), a click expands it at once, and leaving collapses it unless the
/// pointer is back within 300 ms. Runs until its task is cancelled. An error from expand or collapse ends
/// tracking; their implementations must not throw for recoverable conditions.
public protocol TrackIslandHoverUseCase: UseCase<Void, Void> {}
