#if DEBUG
import Foundation
import IKonaDomain
@testable import IKonaPresentation
import IKonaPresentationTestSupport
import SwiftUI
import Testing

/// Draws each feature's compact row at the pill's width, in both languages.
@MainActor
@Suite("Compact pill of each feature")
struct IslandPillProviderTests {
    @Test("Monitor's row fits a 187 pt pill", arguments: ["en", "vi"])
    func monitor(language: String) async throws {
        let model = MonitorPreview.viewModel()
        let task = Task { await model.observe() }
        defer { task.cancel() }
        try #require(await eventually { model.reading != nil })
        try expectRow(MonitorIslandContentProvider(viewModel: model), kind: .monitor, width: 187, language: language)
    }

    @Test("the time to full fits a 196 pt pill", arguments: ["en", "vi"])
    func battery(language: String) async throws {
        let model = BatteryPreviewSupport.viewModel(BatteryPreviewSupport.timeToFull)
        let task = Task { await model.observe() }
        defer { task.cancel() }
        try #require(await eventually { model.snapshot != nil })
        try expectRow(BatteryIslandContentProvider(viewModel: model), kind: .battery, style: .compact,
                      width: 196, language: language)
    }

    @Test("Claude Usage fits an 80 pt pill")
    func claudeUsage() async throws {
        let model = ClaudeUsagePreviewSupport.viewModel(ClaudeUsagePreviewSupport.normal)
        let task = Task { await model.observe() }
        defer { task.cancel() }
        try #require(await eventually { model.snapshot.usage != nil })
        try expectRow(ClaudeUsageIslandContentProvider(viewModel: model), kind: .claudeUsage, width: 80, language: "vi")
    }

    @Test("the next event fits a 78 pt pill", arguments: [59.0, -10])
    func calendar(minutes: Double) async throws {
        let model = CalendarPreviewSupport.viewModel(minutes: minutes)
        let task = Task { await model.observe() }
        defer { task.cancel() }
        try #require(await eventually { model.upcoming?.event != nil })
        let provider = CalendarIslandContentProvider(viewModel: model, pageViewModel: CalendarPreviewSupport.pageViewModel())
        try expectRow(provider, kind: .calendar, width: 78, language: "vi")
    }

    private func expectRow(
        _ provider: any IslandContentProvider, kind: IslandActivityKind, style: IslandAlertStyle? = nil,
        width: CGFloat, language: String
    ) throws {
        let activity = IslandActivity(id: "preview", kind: kind, priority: .normal, startedAt: .distantPast, alertStyle: style)
        let row = try IslandPillRow(provider: provider, activity: activity, language: language)
        #expect(row.width == width)
        #expect(row.left.lowerBound >= 6.5)
        #expect(row.right.lowerBound - row.left.upperBound >= 24)
        #expect(width - row.right.upperBound >= 6.5)
    }
}
#endif
