import IKonaDomain

public struct DefaultObserveClaudeUsageUseCase: ObserveClaudeUsageUseCase {
    private let store: ClaudeUsageStore

    public init(store: ClaudeUsageStore) {
        self.store = store
    }

    public func execute(_ command: Void) async throws -> ObserveClaudeUsageResult {
        ObserveClaudeUsageResult(snapshots: await store.snapshots())
    }
}
