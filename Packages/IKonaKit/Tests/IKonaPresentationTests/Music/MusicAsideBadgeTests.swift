#if DEBUG
import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Music aside badge")
struct MusicAsideBadgeTests {
    @Test("Music draws a badge when pushed aside")
    func providesBadge() {
        let provider = MusicIslandContentProvider(
            viewModel: MusicPreviewSupport.viewModel(nil),
            outputViewModel: MusicPreviewSupport.outputViewModel(),
            mediaKeyViewModel: MusicPreviewSupport.mediaKeyViewModel()
        )
        let activity = IslandActivity(id: "music", kind: .music, priority: .low, startedAt: .distantPast)
        #expect(provider.asideBadge(for: activity) != nil)
    }
}
#endif
