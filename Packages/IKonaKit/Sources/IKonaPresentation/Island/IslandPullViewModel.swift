import CoreGraphics
import Foundation
import IKonaApplication
import IKonaDomain
import Observation
import os
import SwiftUI

/// The open island under the hand: how far a pull stretches it, and which of its two pages it shows.
@Observable
public final class IslandPullViewModel {
    /// What the island shows, as far as a pull is concerned.
    struct Context: Equatable {
        var isOpen = false
        var isAlert = false
        var hasPage = false
        /// The displayed activity's own card is the page already, so a pull offers the home content.
        var isPageActivity = false
        var reduceMotion = false

        var canPull: Bool { isOpen && !isAlert && hasPage }
    }

    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Island")

    /// How much taller than its content the island is.
    private(set) var stretch: CGFloat = 0
    private(set) var isPageShown = false
    /// The page is in the tree from the first pull on, so it is drawn before it has to appear.
    private(set) var isPageMounted = false
    /// Settled as the pull starts: an activity that comes or goes must not change the page being read.
    private(set) var pageIsHome = false
    /// Counts up once the island has closed and when a pull switches its content, not when an alert passes over.
    private(set) var opening = 0
    private(set) var base = IslandPullLayer.shown
    private(set) var page = IslandPullLayer.waiting(for: .up, reduceMotion: false)

    @ObservationIgnored private var context = Context()
    /// Whether the island opened since it was last reset.
    @ObservationIgnored private var hasOpened = false
    @ObservationIgnored private var isPulling = false
    @ObservationIgnored private var isIgnoring = false
    @ObservationIgnored private var wasArmed = false
    @ObservationIgnored private var switchedAt: ContinuousClock.Instant?
    @ObservationIgnored private var reset: Task<Void, Never>?

    private let observeIslandPullUseCase: any ObserveIslandPullUseCase
    private let confirmIslandPullUseCase: any ConfirmIslandPullUseCase
    private let now: () -> ContinuousClock.Instant

    public init(
        observeIslandPullUseCase: any ObserveIslandPullUseCase,
        confirmIslandPullUseCase: any ConfirmIslandPullUseCase,
        now: @escaping () -> ContinuousClock.Instant = { .now }
    ) {
        self.observeIslandPullUseCase = observeIslandPullUseCase
        self.confirmIslandPullUseCase = confirmIslandPullUseCase
        self.now = now
    }

    /// Follows pulls until the calling task is cancelled.
    public func observe() async {
        do {
            for await pull in try await observeIslandPullUseCase.execute().pulls { await follow(pull) }
        } catch is CancellationError {
            return
        } catch {
            Self.logger.error("Observing pulls failed: \(String(describing: error), privacy: .public)")
        }
    }

    func update(_ context: Context) {
        guard self.context != context else { return }
        self.context = context
        if isPulling, !context.canPull {
            isPulling = false
            isIgnoring = true
            settle()
        }
        if !context.hasPage, isPageShown, !context.isAlert { showBase() }
        // An alert borrows the island: what it covers is still there when it leaves.
        if context.isOpen || context.isAlert {
            hasOpened = true
            reset?.cancel()
            reset = nil
        } else if hasOpened, reset == nil {
            reset = Task { [weak self] in
                guard (try? await Task.sleep(for: IslandAnimation.pullReset)) != nil, !Task.isCancelled else { return }
                self?.hasOpened = false
                self?.opening += 1
                self?.showBase()
            }
        }
    }

    func follow(_ pull: IslandPull) async {
        if pull.phase == .clicked { return click() }
        guard !isIgnoring else {
            isIgnoring = pull.phase == .pulling
            return
        }
        if !isPulling {
            guard context.canPull, pull.phase == .pulling else {
                isIgnoring = pull.phase == .pulling
                return
            }
            begin(pull.direction)
        }
        switch pull.phase {
        case .pulling:
            stretch(to: IslandPullStretch.height(forTravel: pull.travel), with: IslandAnimation.pullFollow)
            let isNewlyArmed = pull.isArmed && !wasArmed
            wasArmed = pull.isArmed
            if isNewlyArmed { await confirm() }
        case .released:
            isPulling = false
            settle()
            if pull.isArmed { switchPage(pull.direction) }
        case .cancelled:
            isPulling = false
            settle()
        case .clicked:
            break
        }
    }

    /// Switches at once: down to the page, up from it. It ends a pull it comes in the middle of.
    private func click() {
        isIgnoring = false
        guard context.canPull else { return }
        if isPulling {
            isPulling = false
            settle()
        }
        let direction = isPageShown ? IslandPullDirection.up : .down
        prepare(direction)
        switchPage(direction)
    }

    private func begin(_ direction: IslandPullDirection) {
        isPulling = true
        wasArmed = false
        prepare(direction)
    }

    private func prepare(_ direction: IslandPullDirection) {
        if !isPageShown { pageIsHome = context.isPageActivity }
        isPageMounted = true
        // The hidden layer moves to its side unseen, unless it is still fading from the last switch.
        if switchedAt.map({ now() - $0 > .milliseconds(300) }) ?? true {
            let waiting = IslandPullLayer.waiting(for: direction, reduceMotion: context.reduceMotion)
            if isPageShown { base = waiting } else { page = waiting }
        }
    }

    private func switchPage(_ direction: IslandPullDirection) {
        switchedAt = now()
        let gone = IslandPullLayer.gone(towards: direction, reduceMotion: context.reduceMotion)
        isPageShown.toggle()
        opening += 1
        withAnimation(IslandDrift.page.leaving.animation(reduceMotion: context.reduceMotion)) {
            if isPageShown { base = gone } else { page = gone }
        }
        withAnimation(IslandDrift.page.entering.animation(reduceMotion: context.reduceMotion)) {
            if isPageShown { page = .shown } else { base = .shown }
        }
    }

    private func showBase() {
        reset?.cancel()
        reset = nil
        isPageShown = false
        isPageMounted = false
        base = .shown
        page = .waiting(for: .up, reduceMotion: context.reduceMotion)
    }

    private func settle() {
        stretch(to: 0, with: IslandAnimation.pullRelease)
    }

    /// The springs hand over the size and speed on screen, so a pull that comes midway goes on from there.
    private func stretch(to height: CGFloat, with animation: Animation) {
        let height = context.reduceMotion ? 0 : height
        guard stretch != height else { return }
        withAnimation(animation) { stretch = height }
    }

    private func confirm() async {
        do {
            try await confirmIslandPullUseCase.execute()
        } catch {
            Self.logger.error("Confirming a pull failed: \(String(describing: error), privacy: .public)")
        }
    }
}
