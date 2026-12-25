#if DEBUG
import Foundation
import IKonaApplication
import IKonaDomain
import SwiftUI

/// Use case doubles that feed `#Preview`s with a fixed island.
enum IslandPreviewSupport {
    static let notchedLayout = IslandLayout(
        compactSize: IslandSize(width: 320, height: 32),
        expandedSize: IslandSize(width: 380, height: 180),
        notchWidth: 200
    )
    static let floatingLayout = IslandLayout(
        compactSize: IslandSize(width: 200, height: 32),
        expandedSize: IslandSize(width: 380, height: 180),
        notchWidth: 0
    )
    static let demoActivity = IslandActivity(id: "demo", kind: .demo, priority: .normal, startedAt: .now)

    /// Home content that only names itself.
    struct HomeContent: IslandHomeContentProvider {
        func home() -> AnyView {
            AnyView(Text(verbatim: "Home").foregroundStyle(.white).padding(.top, 48))
        }
    }

    static func viewModel(
        mode: IslandMode,
        layout: IslandLayout,
        activity: IslandActivity? = demoActivity,
        hoverRegion: IslandHoverRegion? = nil,
        aside: IslandActivity? = nil
    ) -> IslandViewModel {
        IslandViewModel(
            observeIslandStateUseCase: FixedStateUseCase(
                snapshot: IslandSnapshot(mode: mode, displayedActivity: activity, asideActivity: aside)
            ),
            observeIslandLayoutUseCase: FixedLayoutUseCase(layout: layout),
            observeIslandHoverUseCase: FixedHoverUseCase(region: hoverRegion),
            observeIslandPreferencesUseCase: FixedPreferencesUseCase(),
            dismissIslandActivityUseCase: NoOpDismissUseCase(),
            dismissIslandAlertsUseCase: NoOpDismissAlertsUseCase(),
            expandIslandUseCase: NoOpExpandUseCase(),
            availableAppearances: [.default, .clear, .glass]
        )
    }
}

private struct FixedStateUseCase: ObserveIslandStateUseCase {
    let snapshot: IslandSnapshot

    func execute(_ command: Void) async throws -> ObserveIslandStateResult {
        ObserveIslandStateResult(snapshots: AsyncStream { $0.yield(snapshot) })
    }
}

private struct FixedLayoutUseCase: ObserveIslandLayoutUseCase {
    let layout: IslandLayout

    func execute(_ command: Void) async throws -> ObserveIslandLayoutResult {
        ObserveIslandLayoutResult(layouts: AsyncStream { $0.yield(layout) })
    }
}

private struct FixedHoverUseCase: ObserveIslandHoverUseCase {
    var region: IslandHoverRegion?

    func execute(_ command: Void) async throws -> ObserveIslandHoverResult {
        ObserveIslandHoverResult(regions: AsyncStream { $0.yield(region) })
    }
}

private struct FixedPreferencesUseCase: ObserveIslandPreferencesUseCase {
    func execute(_ command: Void) async throws -> ObserveIslandPreferencesResult {
        ObserveIslandPreferencesResult(preferences: AsyncStream {
            $0.yield(.default)
            $0.finish()
        })
    }
}

private struct NoOpDismissUseCase: DismissIslandActivityUseCase {
    func execute(_ command: DismissIslandActivityCommand) async throws {}
}

private struct NoOpDismissAlertsUseCase: DismissIslandAlertsUseCase {
    func execute(_ command: Void) async throws {}
}

private struct NoOpExpandUseCase: ExpandIslandUseCase {
    func execute(_ command: ExpandIslandCommand) async throws {}
}
#endif
