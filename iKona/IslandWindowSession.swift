import AppKit
import IKonaApplication
import IKonaDomain
import IKonaInfrastructure
import IKonaPresentation
import Observation
import SwiftUI
import os

/// One island while it is on a display: joins its window to its content and runs its tasks.
final class IslandWindowSession {
    private static let logger = Logger(subsystem: "dev.ngockhanh.iKona", category: "Island")

    let window: AppContainer.IslandWindow
    /// Runs until the window is gone, so a closing island can still play its animation.
    private var windowTasks: [Task<Void, Never>] = []
    private var inputTasks: [Task<Void, Never>] = []

    init(window: AppContainer.IslandWindow, factory: ViewModelFactory, contentRegistry: IslandContentRegistry) {
        self.window = window
        let viewModel = factory.makeIslandViewModel(for: window)
        attachContent(viewModel: viewModel, pull: factory.makeIslandPullViewModel(for: window), contentRegistry: contentRegistry)
        let appearances = Observations { [weak viewModel] in viewModel?.appearance ?? .default }
        windowTasks = [
            Task { @MainActor [weak controller = window.controller] in
                for await appearance in appearances { controller?.setAppearance(appearance) }
            },
            Task { [useCase = window.syncIslandWindowUseCase] in
                do { try await useCase.execute() }
                catch is CancellationError { return }
                catch { Self.logger.error("Island window sync stopped: \(String(describing: error), privacy: .public)") }
            },
        ]
        inputTasks = [
            Task { [useCase = window.trackIslandHoverUseCase] in
                do { try await useCase.execute() }
                catch is CancellationError { return }
                catch { Self.logger.error("Island hover tracking stopped: \(String(describing: error), privacy: .public)") }
            },
            Task { [useCase = window.monitorScreenTakeoverUseCase] in
                do { try await useCase.execute() }
                catch is CancellationError { return }
                catch { Self.logger.error("Screen takeover monitoring stopped: \(String(describing: error), privacy: .public)") }
            },
        ]
    }

    func cancel() { (inputTasks + windowTasks).forEach { $0.cancel() } }

    /// Stops following the pointer and what else can open or conceal the island.
    func cancelInput() { inputTasks.forEach { $0.cancel() } }

    private func attachContent(viewModel: IslandViewModel, pull: IslandPullViewModel, contentRegistry: IslandContentRegistry) {
        let controller = window.controller
        let rootView = IslandRootView(
            viewModel: viewModel, contentRegistry: contentRegistry, pull: pull,
            onBackdropFrameChange: { [weak controller] sample, revision in
                controller?.setBackdropFrame(sample.body, opacity: sample.opacity, layoutRevision: revision,
                                             monitorPresentationRevision: sample.monitorPresentationRevision,
                                             compactHitRegion: sample.compactHitRegion.map { ($0.row, $0.outline) },
                                             expandedMonitorOutline: sample.expandedMonitorOutline)
                controller?.setAsideHitRect(sample.asideHitRect, layoutRevision: revision)
            },
            onCompactExtentChange: { [weak controller] extent, pillWidth in
                controller?.setCompactExtent(leading: extent.leading, trailing: extent.trailing, bottom: extent.bottom,
                                             pillWidth: pillWidth)
            },
            onExpandedSizeChange: { [weak controller] size, revision in
                controller?.setExpandedSize(size, layoutRevision: revision)
            },
            onAdornmentReserveChange: { [weak controller] halfWidth in
                controller?.setCompactAdornmentReserve(halfWidth: halfWidth)
            },
            onMonitorKeyboardEligibilityChange: { [weak controller] eligible in
                controller?.setMonitorKeyboardEligible(eligible)
            },
            onFloatingDepartureChange: { [weak controller] held in
                controller?.setFloatingDepartureHeld(held)
            }
        )
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.sizingOptions = []
        controller.attach(contentView: hostingView) { [weak viewModel] isAvailable in
            viewModel?.setBackdropAvailable(isAvailable)
        }
    }
}
