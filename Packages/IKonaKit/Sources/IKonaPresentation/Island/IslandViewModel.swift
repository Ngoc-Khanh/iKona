import CoreGraphics
import IKonaApplication
import IKonaDomain
import Observation
import os

/// State of the island view: its mode, the activity it shows and its geometry.
@Observable
public final class IslandViewModel {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Island")

    public private(set) var mode = IslandMode.hidden
    private(set) var monitorPresentationRevision: UInt64 = 0
    public private(set) var displayedActivity: IslandActivity?
    /// The activity waiting in the droplet while an alert has the island.
    public private(set) var asideActivity: IslandActivity?
    public private(set) var layout: IslandLayout?
    /// Whether the island has made way for Mission Control or a full-screen app.
    public private(set) var isConcealed = false
    /// The region of the island under the pointer, or `nil` outside it. Compact content reacts to it.
    /// A concealed island reacts to nothing.
    public var hoverRegion: IslandHoverRegion? { isConcealed ? nil : pointerRegion }
    private var pointerRegion: IslandHoverRegion?
    private(set) var isMonitorKeyboardEligible = false
    /// Whether the pointer is over the island, which swells slightly.
    public var isHovering: Bool { hoverRegion != nil }

    /// The appearance to draw: the saved choice when this build can draw it, otherwise Default.
    public private(set) var appearance = IslandAppearance.default
    private var isBackdropAvailable = false
    private let availableAppearances: Set<IslandAppearance>

    public var showsLiquidGlass: Bool { appearance != .default && isBackdropAvailable }

    /// How much of the Clear or Glass profile compact content uses when it has room below the
    /// notch. Default keeps compact content on opaque black, so only expanding brings in its backdrop.
    public func cardTranslucency(roomBelow: CGFloat) -> Double {
        mode == .compact && roomBelow > 0 && appearance != .default ? 1 : 0
    }

    private let observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase
    private let observeIslandStateUseCase: any ObserveIslandStateUseCase
    private let observeIslandLayoutUseCase: any ObserveIslandLayoutUseCase
    private let observeIslandHoverUseCase: any ObserveIslandHoverUseCase
    private let dismissIslandActivityUseCase: any DismissIslandActivityUseCase
    private let dismissIslandAlertsUseCase: any DismissIslandAlertsUseCase
    private let expandIslandUseCase: any ExpandIslandUseCase

    public init(
        observeIslandStateUseCase: any ObserveIslandStateUseCase,
        observeIslandLayoutUseCase: any ObserveIslandLayoutUseCase,
        observeIslandHoverUseCase: any ObserveIslandHoverUseCase,
        observeIslandPreferencesUseCase: any ObserveIslandPreferencesUseCase,
        dismissIslandActivityUseCase: any DismissIslandActivityUseCase,
        dismissIslandAlertsUseCase: any DismissIslandAlertsUseCase,
        expandIslandUseCase: any ExpandIslandUseCase,
        availableAppearances: Set<IslandAppearance>
    ) {
        self.observeIslandStateUseCase = observeIslandStateUseCase
        self.observeIslandLayoutUseCase = observeIslandLayoutUseCase
        self.observeIslandHoverUseCase = observeIslandHoverUseCase
        self.observeIslandPreferencesUseCase = observeIslandPreferencesUseCase
        self.dismissIslandActivityUseCase = dismissIslandActivityUseCase
        self.dismissIslandAlertsUseCase = dismissIslandAlertsUseCase
        self.expandIslandUseCase = expandIslandUseCase
        self.availableAppearances = availableAppearances
    }

    /// The window host reports when its system backdrop is ready to show through the glass.
    public func setBackdropAvailable(_ isAvailable: Bool) {
        isBackdropAvailable = isAvailable
    }

    /// Follows island state, geometry, hover and appearance until the calling task is cancelled.
    public func observe() async {
        await withDiscardingTaskGroup { group in
            group.addTask { await self.observeState() }
            group.addTask { await self.observeLayout() }
            group.addTask { await self.observeHover() }
            group.addTask { await self.observeAppearance() }
        }
    }

    /// Requests dismissal of the identified activity.
    public func dismiss(activityID: IslandActivity.ID) async {
        do {
            try await dismissIslandActivityUseCase.execute(DismissIslandActivityCommand(activityID: activityID))
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Dismissing island activity failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Requests that every alert closes, giving the island back to the activity they pushed aside.
    public func dismissAlerts() async {
        do {
            try await dismissIslandAlertsUseCase.execute()
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Closing the alerts failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Opens the island after the user clicked its compact content.
    public func open(activityID: IslandActivity.ID? = nil) async {
        do {
            try await expandIslandUseCase.execute(ExpandIslandCommand(trigger: .click, expectedActivityID: activityID))
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Expanding the island failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observeState() async {
        do {
            let result = try await observeIslandStateUseCase.execute()
            for await snapshot in result.snapshots {
                mode = snapshot.mode
                monitorPresentationRevision = snapshot.monitorPresentationRevision
                displayedActivity = snapshot.displayedActivity
                asideActivity = snapshot.asideActivity
                isConcealed = snapshot.isConcealed
                isMonitorKeyboardEligible = snapshot.isMonitorKeyboardEligible
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing island state failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observeLayout() async {
        do {
            let result = try await observeIslandLayoutUseCase.execute()
            for await layout in result.layouts {
                self.layout = layout
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing island layout failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observeAppearance() async {
        do {
            let result = try await observeIslandPreferencesUseCase.execute()
            for await preferences in result.preferences {
                let resolved = preferences.appearance.resolved(in: availableAppearances)
                guard appearance != resolved else { continue }
                appearance = resolved
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing island appearance failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func observeHover() async {
        do {
            let result = try await observeIslandHoverUseCase.execute()
            for await region in result.regions {
                pointerRegion = region
            }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing island hover failed: \(String(describing: error), privacy: .public)")
        }
    }
}
