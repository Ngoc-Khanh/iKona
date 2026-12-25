import Foundation
import IKonaApplication
import IKonaDomain
import Testing
@testable import IKonaPresentation

@MainActor
@Suite("Monitor presentation")
struct MonitorPresentationTests {
    private let activity = IslandActivity(
        id: MonitorIslandActivity.id, kind: .monitor, priority: .normal, startedAt: .distantPast,
        prefersInteractivePreview: true
    )

    @Test("Monitor's requested outline leaves room for both compact labels and a wide overview")
    func providerGeometry() {
        let provider = makeProvider()
        #expect(provider.kind == .monitor)
        #expect(provider.compactEntryExtent(for: activity) == IslandCompactExtent(leading: 42, trailing: 37))
        #expect(provider.preferredExpandedSize(for: activity) == IslandSize(width: 480, height: 200))
    }

    @Test("the widest hovered chain fits the symmetric reserve on both screen shapes", arguments: [296.0, 200.0])
    func chainFits(compactWidth: Double) throws {
        let provider = makeProvider()
        let entry = try #require(provider.compactEntryExtent(for: activity))
        let outset = provider.compactAdornmentOutset(for: activity)
        let halfWidth = outset.adornmentReserveHalfWidth(compactWidth: compactWidth, entry: entry)
        let islandLeadingX = halfWidth - (compactWidth / 2 + 42 + 16) * 1.09
        let motion = IslandDropletChainMotion(from: .hidden, showing: true, pace: 1)
        for step in 0...108 {
            let frame = motion.frame(at: Double(step) / 100)
            if frame.cpu.maskOpacity > 0 {
                let leftmost = islandLeadingX + (frame.cpuX - frame.cpu.radius * IslandDroplet.maskScale) * 1.09
                #expect(leftmost > 1)
            }
        }
        #expect(halfWidth > compactWidth / 2 + 144)
    }

    @Test("Monitor fits the 200 pt the panel keeps beside the compact island, so it never resizes the window",
          arguments: [200.0, 261.0, 296.0])
    func fitsStandingReserve(compactWidth: Double) throws {
        let provider = makeProvider()
        let entry = try #require(provider.compactEntryExtent(for: activity))
        let halfWidth = provider.compactAdornmentOutset(for: activity)
            .adornmentReserveHalfWidth(compactWidth: compactWidth, entry: entry)
        // `IslandMetrics.adornmentReserve`, which this module cannot see.
        #expect(halfWidth <= compactWidth / 2 + 200)
    }

    @Test("omit both badges if the screen cannot contain the maximum animated reach")
    func narrowAdornmentFit() {
        let provider = makeProvider()
        let entry = provider.compactEntryExtent(for: activity) ?? .zero
        let outset = provider.compactAdornmentOutset(for: activity)
        func layout(screenWidth: Double) -> IslandLayout {
            .init(compactSize: .init(width: 296, height: 38), expandedSize: .init(width: 480, height: 200),
                  notchWidth: 220, screenWidth: screenWidth)
        }
        #expect(outset.fittingAdornmentReserveHalfWidth(in: layout(screenWidth: 510), entry: entry) == nil)
        #expect(outset.fittingAdornmentReserveHalfWidth(in: layout(screenWidth: 685), entry: entry) == nil)
        #expect(outset.fittingAdornmentReserveHalfWidth(in: layout(screenWidth: 686), entry: entry) == 343)
    }

    @Test("history plots deduplicated stamps, breaks on coalesced missed data, and keeps a real zero")
    func stampedHistory() {
        let rows = [
            row(time: 3, sequence: 1, segment: 0, value: 0.3),
            row(time: 3, sequence: 1, segment: 0, value: 0.3),
            row(time: 4, sequence: 2, segment: 0, value: 0.5),
            row(time: 6, sequence: 4, segment: 1, value: 0),
            row(time: 7, sequence: 5, segment: 1, value: nil),
            row(time: 8, sequence: 6, segment: 1, value: 0.2),
            row(time: 14, sequence: 7, segment: 1, value: 0.4),
        ]
        let series = MonitorChartSeries(readings: rows, stamp: \.cpuSample, value: { $0.cpu?.busy })
        #expect(series.segments.map { $0.map(\.value) } == [[0.3, 0.5], [0], [0.2], [0.4]])
        #expect(series.segments.first?.first?.sampledAt == Date(timeIntervalSince1970: 3))
        #expect(series.latest == Date(timeIntervalSince1970: 14))
        #expect(series.domain == Date(timeIntervalSince1970: -46)...Date(timeIntervalSince1970: 14))
    }

    @Test("the one-minute domain does not backfill sparse history or plot older points")
    func sparseHistory() {
        let rows = [row(time: 1, sequence: 1, segment: 0, value: 0.3),
                    row(time: 63, sequence: 2, segment: 0, value: 0)]
        let series = MonitorChartSeries(readings: rows, stamp: \.cpuSample, value: { $0.cpu?.busy })
        #expect(series.segments.map { $0.map(\.value) } == [[0]])
        #expect(series.domain == Date(timeIntervalSince1970: 3)...Date(timeIntervalSince1970: 63))
    }

    private func row(time: Double, sequence: UInt64, segment: UInt64, value: Double?) -> MonitorReading {
        MonitorReading(
            sampledAt: Date(timeIntervalSince1970: time + 100),
            cpu: value.map { MonitorCPUUsage(busy: $0, user: $0, system: 0, idle: 1 - $0, nice: 0) },
            memory: nil, storage: nil, battery: nil, network: nil,
            cpuSample: MonitorSampleStamp(sampledAt: Date(timeIntervalSince1970: time), sequence: sequence, segment: segment)
        )
    }

    private func makeProvider() -> MonitorIslandContentProvider {
        MonitorIslandContentProvider(viewModel: MonitorViewModel(
            openMonitorUseCase: SpyOpenMonitorUseCase(), observeMonitorReadingsUseCase: StubObserveMonitorReadingsUseCase(),
            dismissIslandActivityUseCase: SpyDismissIslandActivityUseCase()
        ))
    }
}
