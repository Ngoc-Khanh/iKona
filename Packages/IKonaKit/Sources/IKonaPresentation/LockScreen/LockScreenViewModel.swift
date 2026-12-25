import IKonaApplication
import IKonaDomain
import Observation

/// Follows the state the island's lock icon shows.
@Observable
public final class LockScreenViewModel {
    public private(set) var isLocked = false
    /// Whether the indicator is out. On its way out the shackle stays as it was.
    public private(set) var isPresented = false

    private let observeScreenLockUseCase: any ObserveScreenLockUseCase

    public init(observeScreenLockUseCase: any ObserveScreenLockUseCase) {
        self.observeScreenLockUseCase = observeScreenLockUseCase
    }

    public func observe() async {
        do {
            for await state in try await observeScreenLockUseCase.execute().states {
                isPresented = state != .hidden
                if isPresented { isLocked = state == .locked }
            }
        } catch {
            // The stream only ends on cancellation; the icon keeps its last state.
        }
    }
}
