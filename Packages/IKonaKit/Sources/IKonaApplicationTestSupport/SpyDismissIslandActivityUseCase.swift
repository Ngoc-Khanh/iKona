import IKonaApplication
import IKonaDomain

public actor SpyDismissIslandActivityUseCase: DismissIslandActivityUseCase {
    public init() {}

    public private(set) var dismissedIDs: [IslandActivity.ID] = []
    public private(set) var commands: [DismissIslandActivityCommand] = []

    private var beforeDismiss: (@Sendable () async -> Void)?

    public func pauseNext(_ pause: @escaping @Sendable () async -> Void) {
        beforeDismiss = pause
    }

    public func execute(_ command: DismissIslandActivityCommand) async throws {
        let pause = beforeDismiss
        beforeDismiss = nil
        await pause?()
        dismissedIDs.append(command.activityID)
        commands.append(command)
    }
}
