import IKonaDomain

public struct DefaultSyncIslandWindowUseCase: SyncIslandWindowUseCase {
    private let islandStateStore: IslandStateStore
    private let islandWindowPresenter: any IslandWindowPresenter
    private let islandPreferencesRepository: any IslandPreferencesRepository

    public init(
        islandStateStore: IslandStateStore,
        islandWindowPresenter: any IslandWindowPresenter,
        islandPreferencesRepository: any IslandPreferencesRepository
    ) {
        self.islandStateStore = islandStateStore
        self.islandWindowPresenter = islandWindowPresenter
        self.islandPreferencesRepository = islandPreferencesRepository
    }

    public func execute(_ command: Void) async throws {
        await withDiscardingTaskGroup { group in
            group.addTask { await syncMode() }
            group.addTask { await syncDisplay() }
        }
    }

    private func syncMode() async {
        var appliedMode: IslandMode?
        for await snapshot in await islandStateStore.snapshots() where snapshot.mode != appliedMode {
            appliedMode = snapshot.mode
            await islandWindowPresenter.apply(snapshot.mode)
        }
    }

    private func syncDisplay() async {
        var selectedDisplay: IslandDisplay?
        for await preferences in await islandPreferencesRepository.changes()
            where preferences.display != selectedDisplay {
            selectedDisplay = preferences.display
            await islandWindowPresenter.select(preferences.display)
        }
    }
}
