#if DEBUG
import Foundation
import IKonaDomain
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Claude Usage aside badge")
struct ClaudeUsageAsideBadgeTests {
    @Test("Claude Usage draws a badge when pushed aside")
    func providesBadge() {
        let provider = ClaudeUsageIslandContentProvider(
            viewModel: ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.normal)
        )
        let activity = IslandActivity(id: "claudeUsage.session", kind: .claudeUsage, priority: .background,
                                      startedAt: .distantPast)
        #expect(provider.asideBadge(for: activity) != nil)
    }
}
#endif
