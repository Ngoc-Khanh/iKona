import IKonaDomain
import IKonaApplication
import Foundation
import Observation
import os

/// The Claude limits for the island content. One instance is shared by every Claude Usage activity. Does
/// no work until its views call `observe()` or `observeExpansion()`.
@Observable
public final class ClaudeUsageViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "ClaudeUsage")

    public private(set) var snapshot = ClaudeUsageSnapshot()
    /// The time the countdown texts are computed against; renewed on every change and expansion.
    public private(set) var now: Date
    /// Claude's mascot; `nil` while its pictures cannot be had.
    private(set) var mascot: ClaudeUsageMascotSet?

    /// Whether the usage opened from the menu has been looked at, and the wait that ends it otherwise.
    private var hasViewedManual = false
    private var unopenedDismissal: Task<Void, Never>?
    private var wasShowing = false

    private let observeClaudeUsageUseCase: any ObserveClaudeUsageUseCase
    private let refreshClaudeUsageUseCase: any RefreshClaudeUsageUseCase
    private let observeIslandStateUseCase: any ObserveIslandStateUseCase
    private let loadClaudeMascotUseCase: any LoadClaudeMascotUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    private let waitUnopened: () async throws -> Void
    private let currentDate: () -> Date

    public init(
        observeClaudeUsageUseCase: any ObserveClaudeUsageUseCase,
        refreshClaudeUsageUseCase: any RefreshClaudeUsageUseCase,
        observeIslandStateUseCase: any ObserveIslandStateUseCase,
        loadClaudeMascotUseCase: any LoadClaudeMascotUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase,
        waitUnopened: @escaping () async throws -> Void = { try await Task.sleep(for: .seconds(15)) },
        currentDate: @escaping () -> Date = { Date() }
    ) {
        self.observeClaudeUsageUseCase = observeClaudeUsageUseCase
        self.refreshClaudeUsageUseCase = refreshClaudeUsageUseCase
        self.observeIslandStateUseCase = observeIslandStateUseCase
        self.loadClaudeMascotUseCase = loadClaudeMascotUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
        self.waitUnopened = waitUnopened
        self.currentDate = currentDate
        now = currentDate()
    }

    /// The highest limit, or `nil` before the first reading.
    public var ringFraction: Double? { snapshot.usage?.highest?.used }

    public var level: ClaudeUsageLevel { ClaudeUsageLevel(used: ringFraction ?? 0) }

    var pose: ClaudeUsageMascot.Pose {
        switch level {
        case .exhausted: .sleeping
        case .critical: .tired
        case .normal, .elevated: .working
        }
    }

    var sessionLimit: ClaudeUsageLimit? {
        snapshot.usage?.limits.first { $0.window == .session }
    }

    var highestLimit: ClaudeUsageLimit? {
        snapshot.usage?.limits.max { $0.used < $1.used }
    }

    /// Whether pointing at `region` opens the line below the compact island, and with it the room the
    /// compact content grows into.
    func opensHoverRow(at region: IslandHoverRegion?) -> Bool {
        let isCostOnly = snapshot.usage?.isCostOnly == true
        switch region {
        case .leading: return isCostOnly || sessionLimit != nil
        case .trailing: return isCostOnly || highestLimit != nil
        case .center, nil: return false
        }
    }

    /// Follows the limits and loads the mascot until the calling task is cancelled. Run it from `.task`.
    public func observe() async {
        async let mascot: Void = loadMascot()
        await observeUsage()
        await mascot
    }

    /// Follows the island until the calling task is cancelled: opening it on the usage asks for a fresh
    /// reading, and the usage opened from the menu leaves once looked at. Run it from `.task`.
    public func observeExpansion() async {
        do {
            for await island in try await observeIslandStateUseCase.execute().snapshots {
                follow(island)
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing the island failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// The refresh button: reads at once, however recent the last reading is.
    func refreshNow() async {
        await refresh(.manual)
    }

    private func observeUsage() async {
        do {
            for await snapshot in try await observeClaudeUsageUseCase.execute().snapshots {
                now = currentDate()
                self.snapshot = snapshot
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing Claude usage failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func loadMascot() async {
        guard mascot == nil else { return }
        do {
            let artwork = try await loadClaudeMascotUseCase.execute().artwork
            // Off the main actor: trimming the frames takes a moment.
            mascot = await Task.detached { Self.decode(artwork) }.value
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Loading the mascot failed: \(String(describing: error), privacy: .public)")
        }
    }

    private nonisolated static func decode(_ artwork: ClaudeMascotArtwork) -> ClaudeUsageMascotSet? {
        let frames = { (data: Data?) in data.flatMap(ClaudeUsageMascotImage.frames(from:)) }
        guard let still = frames(artwork.still) else { return nil }
        return ClaudeUsageMascotSet(
            still: still, dancing: frames(artwork.dancing), typing: frames(artwork.typing), waving: frames(artwork.waving)
        )
    }

    private func follow(_ island: IslandSnapshot) {
        let activity = island.displayedActivity
        let isShowing = island.mode == .expanded && activity?.kind == .claudeUsage
        if isShowing, !wasShowing {
            now = currentDate()
            // Not awaited, so a slow reading does not hold up the island's changes.
            Task { await refresh(.viewing) }
        }
        wasShowing = isShowing

        let isManual = activity?.id == ClaudeUsageActivityID.manual
        if !isManual {
            hasViewedManual = false
            unopenedDismissal?.cancel()
            unopenedDismissal = nil
        } else if isShowing || island.isPointerInside {
            hasViewedManual = true
            unopenedDismissal?.cancel()
            unopenedDismissal = nil
        } else if hasViewedManual, island.mode != .expanded {
            hasViewedManual = false
            Task { await dismissManual() }
        } else if !hasViewedManual, unopenedDismissal == nil {
            unopenedDismissal = Task {
                do {
                    try await waitUnopened()
                    try Task.checkCancellation()
                } catch {
                    return
                }
                unopenedDismissal = nil
                await dismissManual()
            }
        }
    }

    private func dismissManual() async {
        do {
            try await dismissIslandActivityUseCase.execute(
                DismissIslandActivityCommand(activityID: ClaudeUsageActivityID.manual, waitsForPointerExit: true)
            )
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Dismissing Claude usage failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func refresh(_ trigger: ClaudeUsageRefreshPolicy.Trigger) async {
        do {
            try await refreshClaudeUsageUseCase.execute(RefreshClaudeUsageCommand(trigger: trigger))
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Refreshing Claude usage failed: \(String(describing: error), privacy: .public)")
        }
    }
}
