import SwiftUI

/// Elapsed and remaining time on either side of a bar the user can drag to seek. The bar thickens while
/// it is dragged.
public struct MusicProgressBar: View {
    private static let spacing: CGFloat = 9
    private static let restingHeight: CGFloat = 6
    private static let draggingHeight: CGFloat = 9
    private static let hitHeight: CGFloat = 18

    @State private var viewModel: MusicViewModel
    private let tint: Color
    private let trackColor: Color
    private let timeColor: Color
    @State private var dragFraction: Double?
    @State private var barWidth: CGFloat = 0
    @State private var redraws = 0
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.displayScale) private var displayScale

    /// The default track and time colours suit the black island.
    public init(
        viewModel: MusicViewModel, tint: Color = .white,
        trackColor: Color = .white.opacity(0.15), timeColor: Color = .white.opacity(0.6)
    ) {
        _viewModel = State(initialValue: viewModel)
        self.tint = tint
        self.trackColor = trackColor
        self.timeColor = timeColor
    }

    public var body: some View {
        // Reading `redraws` is what makes each one draw the position again.
        let _ = redraws
        row(at: .now)
            .task(id: redrawInterval) { [redrawInterval] in await redraw(every: redrawInterval) }
    }

    private func row(at date: Date) -> some View {
        let progress = dragFraction ?? viewModel.progress(at: date) ?? 0
        return HStack(spacing: Self.spacing) {
            timeText(viewModel.elapsedText(at: date), alignment: .leading)
            bar(progress: progress)
            timeText(viewModel.remainingText(at: date), alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Playback position", bundle: .module))
        .accessibilityValue(Text(verbatim: viewModel.elapsedText(at: date) ?? ""))
        .accessibilityAdjustableAction { direction in
            let step = direction == .increment ? 0.05 : -0.05
            Task { await viewModel.seek(toFraction: (viewModel.progress(at: .now) ?? 0) + step) }
        }
    }

    /// Redraws the moving position until the view goes away, playback pauses or the island hides. A
    /// `TimelineView` would run the display link, and lay the window out on every screen refresh, for any
    /// schedule this fast.
    private func redraw(every interval: Duration?) async {
        guard let interval else { return }
        while !Task.isCancelled {
            redraws &+= 1
            try? await Task.sleep(for: interval, tolerance: interval / 10)
        }
    }

    /// `nil` while nothing moves or the island hides the bar.
    private var redrawInterval: Duration? {
        guard isVisible else { return nil }
        return MusicProgressCadence.interval(for: viewModel.nowPlaying, pixels: barWidth * displayScale)
    }

    private func timeText(_ text: String?, alignment: Alignment) -> some View {
        Text(verbatim: text ?? "")
            .font(.system(size: 11, weight: .medium).monospacedDigit())
            .foregroundStyle(timeColor)
            .fixedSize()
            .frame(minWidth: 22, alignment: alignment)
    }

    private func bar(progress: Double) -> some View {
        let isDragging = dragFraction != nil
        return GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(trackColor)
                Capsule().fill(tint).frame(width: width * min(max(progress, 0), 1))
            }
            .frame(height: isDragging ? Self.draggingHeight : Self.restingHeight)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in dragFraction = width > 0 ? value.location.x / width : 0 }
                    .onEnded { value in
                        let fraction = width > 0 ? value.location.x / width : 0
                        Task {
                            await viewModel.seek(toFraction: fraction)
                            dragFraction = nil
                        }
                    }
            )
        }
        .frame(height: Self.hitHeight)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { barWidth = $0 }
        .animation(.spring(duration: 0.3, bounce: 0), value: isDragging)
    }
}

#if DEBUG
#Preview("Progress") {
    let viewModel = MusicPreviewSupport.viewModel(MusicPreviewSupport.playing)
    MusicProgressBar(viewModel: viewModel)
        .padding()
        .frame(width: 380)
        .background(.black)
        .task { await viewModel.observe() }
}
#endif
