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
        var appliedRevision: UInt64?
        for await snapshot in await islandStateStore.snapshots() {
            let revision = snapshot.monitorPresentationRevision
            guard snapshot.mode != appliedMode || revision != appliedRevision else { continue }
            appliedMode = snapshot.mode
            appliedRevision = revision
            await islandWindowPresenter.apply(snapshot.mode, monitorPresentationRevision: revision,
                                              isExpandedMonitor: snapshot.isExpandedMonitor)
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
