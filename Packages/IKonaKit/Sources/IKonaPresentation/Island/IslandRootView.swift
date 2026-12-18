import IKonaDomain
import SwiftUI

/// The island outline, sized by mode, with the displayed activity's content from its provider.
public struct IslandRootView: View {
    /// Space between the compact content and the island's sides.
    private static let compactInset: CGFloat = 7
    /// Bottom corner radius of a compact island that made room below for its content.
    private static let extendedBottomCornerRadius: CGFloat = 18

    @State private var viewModel: IslandViewModel
    @State private var widgetSwap = IslandWidgetSwap()
    @State private var departure = IslandAdornmentDeparture()
    @State private var adornmentIsOut = false
    private let contentRegistry: IslandContentRegistry
    private let onCompactExtentChange: (IslandCompactExtent) -> Void
    private let onBackdropFrameChange: (CGRect, Double) -> Void
    private let onExpandedSizeChange: (IslandSize?) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        viewModel: IslandViewModel, contentRegistry: IslandContentRegistry,
        onBackdropFrameChange: @escaping (CGRect, Double) -> Void = { _, _ in },
        onCompactExtentChange: @escaping (IslandCompactExtent) -> Void = { _ in },
        onExpandedSizeChange: @escaping (IslandSize?) -> Void = { _ in }
    ) {
        _viewModel = State(initialValue: viewModel)
        self.contentRegistry = contentRegistry
        self.onBackdropFrameChange = onBackdropFrameChange
        self.onCompactExtentChange = onCompactExtentChange
        self.onExpandedSizeChange = onExpandedSizeChange
    }

    public var body: some View {
        ZStack(alignment: .top) {
            if let layout = viewModel.layout {
                island(layout: contentExpandedSize.map { layout.withExpandedSize(fitting: $0) } ?? layout)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onChange(of: activeExtent) { _, extent in onCompactExtentChange(extent) }
        .onChange(of: contentExpandedSize, initial: true) { _, size in onExpandedSizeChange(size) }
        .onChange(of: requestedFrame, initial: true) { _, frame in
            departure.update(frame, adornmentIsOut: adornmentIsOut, keepsIslandOnScreen: viewModel.layout?.hasNotch ?? false)
        }
        .task(id: departure.isHolding ? departure.generation : nil) {
            let ticket = departure.generation
            guard departure.isHolding, (try? await Task.sleep(for: IslandAdornmentDeparture.maximumWait)) != nil else { return }
            departure.release(ticket)
        }
        .onChange(of: swapInput, initial: true) { _, input in updateWidget(input) }
        .task { await viewModel.observe() }
    }

    private var requestedFrame: IslandAdornmentDeparture.Frame {
        .init(activity: viewModel.displayedActivity, mode: viewModel.mode)
    }

    /// The mode the island draws, which trails the requested one while a leaving adornment goes back in.
    private var mode: IslandMode { departure.shown.mode }

    private var swapInput: IslandWidgetSwap.Input {
        let activity = departure.shown.activity
        let extent: IslandCompactExtent?
        if let activity {
            extent = contentRegistry.provider(for: activity.kind).compactEntryExtent(for: activity)
        } else {
            extent = .zero
        }
        return .init(activity: activity, mode: mode, reduceMotion: reduceMotion, declaredExtent: extent)
    }

    /// The expanded size the displayed activity asks for, or `nil` for the standard one.
    private var contentExpandedSize: IslandSize? {
        viewModel.layout.flatMap { contentRegistry.expandedSize(for: widgetSwap.activity, in: $0) }
    }

    private func updateWidget(_ input: IslandWidgetSwap.Input) {
        var next = widgetSwap
        if let ticket = next.update(input.activity, mode: input.mode, reduceMotion: input.reduceMotion,
                                    declaredExtent: input.declaredExtent) {
            withAnimation(IslandAnimation.compactHandoffClose, completionCriteria: .logicallyComplete) {
                widgetSwap = next
            } completion: {
                withAnimation(IslandAnimation.compactHandoffOpen) { widgetSwap.finish(ticket) }
            }
        } else if widgetSwap.isClosing && !next.isClosing && input.mode == .compact && !input.reduceMotion {
            withAnimation(IslandAnimation.compactHandoffOpen) { widgetSwap = next }
        } else {
            widgetSwap = next
        }
    }

    /// Each branch keeps one concrete shape type, so its corner radii interpolate during the spring.
    @ViewBuilder
    private func island(layout: IslandLayout) -> some View {
        let expanded = mode == .expanded
        let hasRoomBelow = activeExtent.bottom > 0
        if layout.hasNotch {
            island(layout: layout, outline: IslandShape(
                topCornerRadius: expanded ? 16 : 6,
                bottomCornerRadius: expanded ? 32 : hasRoomBelow ? Self.extendedBottomCornerRadius : 10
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
        let width = widgetSwap.isClosing ? IslandWidgetSwap.closedWidth(for: layout) : size.width
        let extent = activeExtent
        let hoverScale = isSwelling(layout: layout) ? IslandAnimation.hoverScale : CGSize(width: 1, height: 1)
        let expanded = mode == .expanded
        let animation = IslandAnimation.modeChange(to: mode, reduceMotion: reduceMotion)
        return IslandSurface(
            outline: outline, width: width + extent.leading + extent.trailing, height: size.height + extent.bottom,
            compactWidth: layout.compactSize.width, compactHeight: layout.compactSize.height,
            horizontalScale: hoverScale.width, verticalScale: hoverScale.height,
            centerOffset: (extent.trailing - extent.leading) / 2,
            expansion: expanded ? 1 : 0, cardTranslucency: viewModel.cardTranslucency(roomBelow: extent.bottom),
            showsLiquidGlass: viewModel.showsLiquidGlass,
            onBackdropFrameChange: onBackdropFrameChange,
            adornment: { compactAdornment(height: layout.compactSize.height) }
        ) {
            ZStack(alignment: .top) { content(layout: layout) }
                .modifier(IslandSwapVisibility(
                    openness: widgetSwap.isClosing ? 0 : 1, closing: widgetSwap.isClosing, reduceMotion: reduceMotion
                ))
        }
            .opacity(mode == .hidden && !layout.hasNotch ? 0 : 1)
            .animation(animation, value: mode)
            .animation(animation, value: reduceMotion || expanded ? widgetSwap.activity?.id : nil)
            .animation(IslandAnimation.hover(reduceMotion: reduceMotion), value: viewModel.isHovering)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("iKona island", bundle: .module))
    }

    @ViewBuilder
    private func compactAdornment(height: CGFloat) -> some View {
        if let activity = widgetSwap.activity {
            let provider = contentRegistry.provider(for: activity.kind)
            let isVisible = mode == .compact && !widgetSwap.isClosing && !departure.isHolding
            Color.clear.frame(height: height)
                .overlay(alignment: .leading) {
                    provider.compactAdornment(for: activity, edge: .leading)
                        .frame(width: 0)
                }
                .overlay(alignment: .trailing) {
                    provider.compactAdornment(for: activity, edge: .trailing)
                        .frame(width: 0)
                }
                .opacity(isVisible || departure.isHolding ? 1 : 0)
                .environment(\.isIslandContentVisible, isVisible)
                .onPreferenceChange(IslandAdornmentPresenceKey.self) { isOut in
                    adornmentIsOut = isOut
                    if !isOut { departure.release() }
                }
                .id(activity.id)
        }
    }

    /// Drop the peek in the same update as the mode, before the widget handoff catches up.
    private var activeExtent: IslandCompactExtent {
        mode == .compact ? widgetSwap.extent : .zero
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

    /// Both layouts stay in the hierarchy so they can follow the island's spring: the expanded one
    /// grows from compact size while sharpening, the compact one blurs away, and back on collapse. Scale
    /// follows the outline's spring; blur, fade and offset use `contentReveal`, so appearing content
    /// trails the outline slightly and leaving content is gone before the outline shrinks past it. Each
    /// learns whether it is the one on screen through `isIslandContentVisible`. With no activity, the
    /// home content grows out of the notch the same way. The home layer sits outside the activity's
    /// identity, so an activity whose expanded content is the home content (`expandedActivityKind`)
    /// comes and goes without swapping the expanded island.
    private func content(layout: IslandLayout) -> some View {
        let activity = widgetSwap.activity
        let showsHome = contentRegistry.showsHome(for: activity)
        return ZStack(alignment: .top) {
            if let activity {
                let provider = contentRegistry.provider(for: activity.kind)
                ZStack(alignment: .top) {
                    compactLayer(provider: provider, activity: activity, layout: layout)
                    if !showsHome {
                        expandedLayer(
                            provider.expanded(for: activity, actions: actions(for: activity)),
                            layout: layout,
                            surroundsNotch: provider.expandedContentSurroundsNotch
                        )
                    }
                }
                .id(activity.id)
                .transition(mode == .compact && !reduceMotion ? .identity : IslandAnimation.contentSwap(reduceMotion: reduceMotion))
            }
            if showsHome, let home = contentRegistry.home {
                expandedLayer(home.home(), layout: layout, surroundsNotch: true)
                    .transition(mode == .compact && !reduceMotion ? .identity : IslandAnimation.contentSwap(reduceMotion: reduceMotion))
            }
        }
    }

    private func compactLayer(
        provider: any IslandContentProvider,
        activity: IslandActivity,
        layout: IslandLayout
    ) -> some View {
        let mode = self.mode
        let blur = reduceMotion ? 0 : IslandAnimation.contentBlurRadius
        let extent = activeExtent
        let notchWidth = CGFloat(layout.notchWidth)
        let sideWidth = (CGFloat(layout.compactSize.width) - notchWidth) / 2
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                // Sides keep their place beside the notch, drawing into the room beyond; `ZStack` keeps an empty side's width.
                ZStack { provider.compactLeading(for: activity) }
                    .environment(\.islandEntranceAnchor, .trailing)
                    .padding(.leading, Self.compactInset)
                    .frame(width: sideWidth)
                    .frame(width: sideWidth + extent.leading, alignment: .trailing)
                Color.clear.frame(width: notchWidth)
                ZStack { provider.compactTrailing(for: activity) }
                    .environment(\.islandEntranceAnchor, .leading)
                    .padding(.trailing, Self.compactInset)
                    .frame(width: sideWidth)
                    .frame(width: sideWidth + extent.trailing, alignment: .leading)
            }
            .frame(height: layout.compactSize.height)
            provider.compactBottom(for: activity)
                .frame(maxWidth: .infinity)
                .frame(height: extent.bottom, alignment: .top)
        }
        .frame(
            width: layout.compactSize.width + extent.leading + extent.trailing,
            height: layout.compactSize.height + extent.bottom,
            alignment: .top
        )
        .onPreferenceChange(IslandCompactExtentKey.self) { extent in
            var next = widgetSwap
            next.setPreferredExtent(extent, for: activity.id)
            let animation = activeExtent == next.extent ? nil : IslandAnimation.compactExtentChange(
                from: activeExtent, to: next.extent, reduceMotion: reduceMotion
            )
            withAnimation(animation) { widgetSwap = next }
        }
        .environment(\.islandHoverRegion, mode == .compact ? viewModel.hoverRegion : nil)
        .scaleEffect(mode == .expanded && !reduceMotion ? 1.3 : 1, anchor: .top)
        .animation(IslandAnimation.contentReveal(appearing: mode == .compact, reduceMotion: reduceMotion)) {
            $0.blur(radius: mode == .compact ? 0 : blur)
                .opacity(mode == .compact ? 1 : 0)
        }
        // Hovering only swells the compact island; a click opens it. Buttons inside the content win over
        // this tap, so they never also open the island.
        .contentShape(Rectangle())
        .onTapGesture { Task { await viewModel.open() } }
        .allowsHitTesting(mode == .compact)
        .accessibilityAction { Task { await viewModel.open() } }
        .accessibilityHidden(mode != .compact)
        .environment(\.isIslandContentVisible, mode == .compact)
    }

    private func expandedLayer(_ content: AnyView, layout: IslandLayout, surroundsNotch: Bool) -> some View {
        let mode = self.mode
        let blur = reduceMotion ? 0 : IslandAnimation.contentBlurRadius
        let compactScale = reduceMotion ? 1 : IslandAnimation.collapsedContentScale
        return content
            .padding(.top, layout.hasNotch && !surroundsNotch ? layout.compactSize.height : 0)
            .frame(width: layout.expandedSize.width, height: layout.expandedSize.height, alignment: .top)
            .scaleEffect(mode == .expanded ? 1 : compactScale, anchor: .top)
            .animation(IslandAnimation.contentReveal(appearing: mode == .expanded, reduceMotion: reduceMotion)) {
                $0.blur(radius: mode == .expanded ? 0 : blur)
                    .opacity(mode == .expanded ? 1 : 0)
                    .offset(y: mode == .expanded || reduceMotion ? 0 : IslandAnimation.collapsedContentOffset)
            }
            .allowsHitTesting(mode == .expanded)
            .accessibilityHidden(mode != .expanded)
            .environment(\.isIslandContentVisible, mode == .expanded)
    }

    private func actions(for activity: IslandActivity) -> IslandContentActions {
        IslandContentActions(dismiss: { [viewModel] in
            Task { await viewModel.dismiss(activityID: activity.id) }
        })
    }
}
