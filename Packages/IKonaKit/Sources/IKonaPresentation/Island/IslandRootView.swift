import IKonaDomain
import SwiftUI

/// The island outline, sized by mode, with the displayed activity's content from its provider.
public struct IslandRootView: View {
    /// Bottom corner radius of a compact island that made room below for its content.
    private static let extendedBottomCornerRadius: CGFloat = 18

    @State private var viewModel: IslandViewModel
    @State private var pull: IslandPullViewModel?
    @State private var widgetSwap = IslandWidgetSwap()
    @State private var departure = IslandAdornmentDeparture()
    @State private var adornmentIsOut = false
    @State private var expandedTransition = IslandExpandedTransition()
    private let contentRegistry: IslandContentRegistry
    private let onCompactExtentChange: (IslandCompactExtent, CGFloat?) -> Void
    private let onBackdropFrameChange: (IslandSurfaceSample, UInt64) -> Void
    private let onExpandedSizeChange: (IslandSize?, UInt64) -> (@MainActor () -> Void)?
    private let onAdornmentReserveChange: (CGFloat) -> Void
    private let onMonitorKeyboardEligibilityChange: (Bool) -> Void
    private let onFloatingDepartureChange: (Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// - Parameter onCompactExtentChange: the extra compact room and, without a notch, the pill's width before it.
    public init(
        viewModel: IslandViewModel, contentRegistry: IslandContentRegistry, pull: IslandPullViewModel? = nil,
        onBackdropFrameChange: @escaping (IslandSurfaceSample, UInt64) -> Void = { _, _ in },
        onCompactExtentChange: @escaping (IslandCompactExtent, CGFloat?) -> Void = { _, _ in },
        onExpandedSizeChange: @escaping (IslandSize?, UInt64) -> (@MainActor () -> Void)? = { _, _ in nil },
        onAdornmentReserveChange: @escaping (CGFloat) -> Void = { _ in },
        onMonitorKeyboardEligibilityChange: @escaping (Bool) -> Void = { _ in },
        onFloatingDepartureChange: @escaping (Bool) -> Void = { _ in }
    ) {
        _viewModel = State(initialValue: viewModel)
        _pull = State(initialValue: pull)
        self.contentRegistry = contentRegistry
        self.onBackdropFrameChange = onBackdropFrameChange
        self.onCompactExtentChange = onCompactExtentChange
        self.onExpandedSizeChange = onExpandedSizeChange
        self.onAdornmentReserveChange = onAdornmentReserveChange
        self.onMonitorKeyboardEligibilityChange = onMonitorKeyboardEligibilityChange
        self.onFloatingDepartureChange = onFloatingDepartureChange
    }

    public var body: some View {
        ZStack(alignment: .top) {
            if let layout = expandedTransition.shown.layout {
                IslandPullStretchReader(pull: pull, content: island(
                    layout: pill(expandedTransition.shown.size.map { layout.withExpandedSize(fitting: $0) } ?? layout)
                ))
                    .id(layout.revision)
                    .transition(.identity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onChange(of: compactOutline, initial: true) { _, outline in onCompactExtentChange(outline.extent, outline.pillWidth) }
        .onChange(of: expandedTarget, initial: true) { _, target in
            expandedTransition.update(target, setExpandedSize: onExpandedSizeChange)
        }
        .onChange(of: requestedFrame, initial: true) { _, frame in
            departure.update(frame, adornmentIsOut: adornmentIsOut, keepsIslandOnScreen: viewModel.layout?.hasNotch ?? false,
                             reduceMotion: reduceMotion)
        }
        .task(id: departure.isHolding ? departure.generation : nil) {
            let ticket = departure.generation
            guard departure.isHolding, (try? await Task.sleep(for: departure.wait)) != nil else { return }
            departure.release(ticket)
        }
        .onChange(of: swapInput, initial: true) { _, input in updateWidget(input) }
        .task(id: mode == .hidden) {
            guard mode == .hidden, (try? await Task.sleep(for: IslandAnimation.hideDuration)) != nil else { return }
            widgetSwap.finishFading()
        }
        .onChange(of: adornmentReserve, initial: true) { _, width in onAdornmentReserveChange(width) }
        .onChange(of: monitorKeyboardEligible, initial: true) { _, eligible in
            onMonitorKeyboardEligibilityChange(eligible)
        }
        .onChange(of: departure.isHolding && viewModel.layout?.hasNotch == false) { _, holding in
            onFloatingDepartureChange(holding)
        }
        .onChange(of: pullContext, initial: true) { _, context in pull?.update(context) }
        .task { await viewModel.observe() }
        .task { await pull?.observe() }
    }

    private var pullContext: IslandPullViewModel.Context {
        let activity = widgetSwap.activity
        return .init(isOpen: mode == .expanded && viewModel.mode == .expanded && !viewModel.isConcealed,
                     isAlert: activity?.alertStyle != nil || viewModel.displayedActivity?.alertStyle != nil,
                     hasPage: contentRegistry.hasPullPage(for: activity),
                     isPageActivity: contentRegistry.isPullPageActivity(activity), reduceMotion: reduceMotion)
    }

    /// The page a pull opened is on screen in place of the activity's own content.
    private var showsPullPage: Bool { pull?.isPageShown == true && widgetSwap.activity?.alertStyle == nil }

    private var monitorKeyboardEligible: Bool {
        viewModel.isMonitorKeyboardEligible && mode == .expanded && widgetSwap.activity?.kind == .monitor && !showsPullPage
    }

    private var adornmentReserve: CGFloat {
        guard let layout = viewModel.layout else { return 0 }
        return [viewModel.displayedActivity, departure.shown.activity, widgetSwap.activity].compactMap { $0 }
            .compactMap { contentRegistry.adornmentReserve(for: $0, in: layout) }.max() ?? 0
    }

    private var requestedFrame: IslandAdornmentDeparture.Frame {
        .init(activity: viewModel.displayedActivity, mode: viewModel.mode, isConcealed: viewModel.isConcealed,
              asideID: badgedAside?.id)
    }

    /// The aside activity, if its provider draws a badge.
    private var badgedAside: IslandActivity? {
        viewModel.asideActivity.flatMap {
            contentRegistry.provider(for: $0.kind).asideBadge(for: $0) == nil ? nil : $0
        }
    }

    /// Nothing while a leaving adornment still holds the island, or once the alert starts to leave.
    private var droppedAside: IslandActivity? { departure.shown.asideID == nil ? nil : badgedAside }

    /// The mode the island draws, which trails the requested one while a leaving adornment goes back in.
    private var mode: IslandMode { expandedTransition.shown.mode }

    private var swapInput: IslandWidgetSwap.Input {
        let activity = departure.shown.activity
        let provider = activity.map { contentRegistry.provider(for: $0.kind) }
        let extent = activity.flatMap { provider?.compactEntryExtent(for: $0) }
        return .init(activity: activity, mode: departure.shown.mode, reduceMotion: reduceMotion,
                     declaredExtent: activity == nil ? .zero : extent,
                     contentWidth: activity.flatMap { provider?.compactContentWidth(for: $0) })
    }

    private var expandedTarget: IslandExpandedTransition.Target {
        let size = showsPullPage ? nil : viewModel.layout.flatMap { contentRegistry.expandedSize(for: widgetSwap.activity, in: $0) }
        return .init(mode: departure.shown.mode, size: size, layout: viewModel.layout)
    }

    private func updateWidget(_ input: IslandWidgetSwap.Input) {
        var next = widgetSwap
        if let ticket = next.update(input.activity, mode: input.mode, reduceMotion: input.reduceMotion,
                                    declaredExtent: input.declaredExtent, contentWidth: input.contentWidth) {
            guard next.handoff != .glide else { return glide(to: next, ticket: ticket) }
            withAnimation(IslandAnimation.handoffClose(for: next.handoff), completionCriteria: .logicallyComplete) {
                widgetSwap = next
            } completion: {
                withAnimation(IslandAnimation.handoffOpen(after: widgetSwap.handoff)) { widgetSwap.finish(ticket) }
            }
        } else if widgetSwap.isClosing && !next.isClosing && input.mode == .compact && !input.reduceMotion {
            // A glide's width may only be moving now: the next room came late, or the swap turned back.
            let glides = widgetSwap.handoff == .glide && widgetSwap.extent != next.extent
            withAnimation(glides ? IslandAnimation.compactGlide : IslandAnimation.handoffOpen(after: widgetSwap.handoff)) {
                widgetSwap = next
            }
        } else if widgetSwap.activity?.kind == .lockScreen && next.activity != nil && !input.reduceMotion {
            // The lock indicator has already closed onto the notch in its own window.
            withAnimation(IslandAnimation.compactHandoffOpen) { widgetSwap = next }
        } else if !input.reduceMotion && (next.handoff == .glide || movesPill(to: next, in: input.mode)) {
            // The next content's room arrived after the glide began, or a fading pill came back at another width.
            withAnimation(IslandAnimation.compactGlide) { widgetSwap = next }
        } else if widgetSwap.isOnNotch && input.mode == .hidden && viewModel.layout?.hasNotch == false {
            // Hidden while closed to a dot: it grows back from there as it fades instead of jumping.
            withAnimation(IslandAnimation.modeChange(to: .hidden, reduceMotion: input.reduceMotion)) { widgetSwap = next }
        } else {
            widgetSwap = next
        }
    }

    private func movesPill(to next: IslandWidgetSwap, in mode: IslandMode) -> Bool {
        viewModel.layout?.hasNotch == false && mode == .compact && !next.appearsInPlace
            && next.contentWidth != widgetSwap.contentWidth
    }

    /// The outline moves once, to the next width; the next content mounts before it lands.
    private func glide(to next: IslandWidgetSwap, ticket: Int) {
        withAnimation(IslandAnimation.compactGlide) { widgetSwap = next }
        Task {
            guard (try? await Task.sleep(for: IslandAnimation.compactGlideReveal)) != nil else { return }
            withAnimation(IslandAnimation.handoffOpen(after: widgetSwap.handoff)) { widgetSwap.finish(ticket) }
        }
    }

    /// Each branch keeps one concrete shape type, so its corner radii interpolate during the spring.
    @ViewBuilder
    private func island(layout: IslandLayout) -> some View {
        let expanded = mode == .expanded
        let hasRoomBelow = activeExtent.bottom > 0
        if layout.hasNotch {
            island(layout: layout, outline: IslandShape(
                topCornerRadius: expanded ? 16 : IslandSpacing.compactTopCornerRadius,
                bottomCornerRadius: expanded ? 32 : hasRoomBelow ? Self.extendedBottomCornerRadius : IslandSpacing.compactBottomCornerRadius
            ))
        } else {
            island(layout: layout, outline: RoundedRectangle(
                cornerRadius: expanded ? 32 : hasRoomBelow ? Self.extendedBottomCornerRadius
                    : layout.compactSize.height / 2,
                style: .continuous
            ))
        }
    }

    private func island(layout: IslandLayout, outline: some Shape) -> some View {
        let size = layout.size(for: mode)
        let width = widgetSwap.isOnNotch ? IslandWidgetSwap.closedWidth(for: layout) : size.width
        let extent = activeExtent
        let hoverScale = isSwelling(layout: layout) ? IslandAnimation.hoverScale : CGSize(width: 1, height: 1)
        let expanded = mode == .expanded
        let animation = IslandAnimation.modeChange(to: mode, reduceMotion: reduceMotion)
        // A pill that was gone fades in where it rests, so only its opacity animates.
        let outlineAnimation = !layout.hasNotch && mode == .compact && widgetSwap.appearsInPlace ? nil : animation
        let asideInset: CGFloat = expanded && !layout.hasNotch ? 3 : 0
        return IslandSurface(
            outline: outline, width: width + extent.leading + extent.trailing, height: size.height + extent.bottom,
            compactWidth: layout.compactSize.width, compactHeight: layout.compactSize.height,
            horizontalScale: hoverScale.width, verticalScale: hoverScale.height,
            centerOffset: (extent.trailing - extent.leading) / 2,
            expansion: expanded ? 1 : 0, cardTranslucency: viewModel.cardTranslucency(roomBelow: extent.bottom),
            showsLiquidGlass: viewModel.showsLiquidGlass,
            onBackdropFrameChange: { sample in onBackdropFrameChange(sample, layout.revision) },
            monitorPresentationRevision: viewModel.monitorPresentationRevision,
            interactiveCompactWidth: widgetSwap.interactiveCompactWidth(
                mode: mode == viewModel.mode ? mode : .hidden, requested: viewModel.displayedActivity,
                baseWidth: layout.compactSize.width
            ),
            isExpandedMonitor: expanded && !showsPullPage && viewModel.mode == .expanded && !viewModel.isConcealed
                && widgetSwap.activity?.kind == .monitor && widgetSwap.activity?.id == viewModel.displayedActivity?.id,
            asideInset: asideInset,
            onAsideClick: droppedAside == nil ? nil : { Task { await viewModel.dismissAlerts() } },
            adornment: {
                IslandAdornmentLayer(
                    contentRegistry: contentRegistry, layout: layout, activity: widgetSwap.activity,
                    isVisible: mode == .compact && !widgetSwap.isClosing && !departure.isHolding,
                    isHolding: departure.isHolding, aside: droppedAside, asideInset: asideInset
                )
            }
        ) {
            IslandContentStack(
                contentRegistry: contentRegistry, viewModel: viewModel, widgetSwap: $widgetSwap, layout: layout,
                mode: mode, extent: activeExtent, isHeld: widgetSwap.activity?.id != departure.shown.activity?.id,
                isMonitorPinned: monitorKeyboardEligible, pull: pull
            )
        }
            .animation(outlineAnimation, value: mode)
            .animation(outlineAnimation, value: expanded ? layout.expandedSize : nil)
            .animation(outlineAnimation, value: reduceMotion || expanded ? widgetSwap.activity?.id : nil)
            .animation(IslandAnimation.hover(reduceMotion: reduceMotion), value: viewModel.isHovering)
            .opacity(!layout.hasNotch && (mode == .hidden || widgetSwap.activity?.kind == .lockScreen) ? 0 : 1)
            .animation(animation, value: mode)
            .animation(animation, value: reduceMotion || expanded ? widgetSwap.activity?.id : nil)
            .onPreferenceChange(IslandAdornmentPresenceKey.self) { isOut in
                adornmentIsOut = isOut
                if !isOut { departure.releaseAdornment() }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("iKona island", bundle: .module))
    }

    /// Drop the peek in the same update as the mode, before the widget handoff catches up.
    /// A pill has no notch to close onto, so it keeps its room while it fades out.
    private var activeExtent: IslandCompactExtent {
        switch mode {
        case .compact: widgetSwap.extent
        case .hidden: viewModel.layout?.hasNotch == false ? widgetSwap.extent.union(widgetSwap.leavingExtent) : .zero
        case .expanded: .zero
        }
    }

    private func pill(_ layout: IslandLayout) -> IslandLayout {
        IslandPill.layout(layout, contentWidth: widgetSwap.contentWidth, roomBelow: activeExtent.bottom)
    }

    private var compactOutline: IslandCompactOutline {
        .init(extent: activeExtent, pillWidth: viewModel.layout.flatMap { $0.hasNotch ? nil : pill($0).compactSize.width })
    }

    /// A hovered compact island, or a hovered resting one with home content behind the notch, swells
    /// slightly from its top edge, hinting that it will expand. Content drawn below the compact row
    /// already makes the island bigger, so it does not swell then and its text keeps its size.
    private func isSwelling(layout: IslandLayout) -> Bool {
        guard !widgetSwap.isClosing, viewModel.isHovering, !reduceMotion, activeExtent.bottom == 0 else { return false }
        return switch mode {
        case .compact: true
        case .hidden: layout.hasNotch && contentRegistry.home != nil
        case .expanded: false
        }
    }
}
