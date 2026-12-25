import SwiftUI

/// The output volume between a speaker symbol and the percentage, drawn like the progress bar it
/// replaces. Dragging changes the system volume as it goes.
public struct MusicVolumeBar: View {
    private static let spacing: CGFloat = 9
    private static let restingHeight: CGFloat = 6
    private static let draggingHeight: CGFloat = 9
    private static let hitHeight: CGFloat = 18
    private static let step = 0.0625

    @State private var viewModel: MusicOutputViewModel
    @State private var isDragging = false

    public init(viewModel: MusicOutputViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    public var body: some View {
        let volume = viewModel.volume
        HStack(spacing: Self.spacing) {
            Image(systemName: MusicOutputSymbol.volume(volume))
                .font(.system(size: 11, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: 22, alignment: .leading)
            bar(volume: volume ?? 0)
            Text(verbatim: volume.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "")
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .fixedSize()
                .frame(minWidth: 30, alignment: .trailing)
        }
        .foregroundStyle(.white.opacity(0.5))
        .disabled(volume == nil)
        .opacity(volume == nil ? 0.4 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Volume", bundle: .module))
        .accessibilityValue(Text(verbatim: volume.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? ""))
        .accessibilityAdjustableAction { direction in
            let delta = direction == .increment ? Self.step : -Self.step
            Task { await viewModel.setVolume((volume ?? 0) + delta) }
        }
    }

    private func bar(volume: Double) -> some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.15))
                Capsule().fill(.white).frame(width: width * volume)
            }
            .frame(height: isDragging ? Self.draggingHeight : Self.restingHeight)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        let fraction = width > 0 ? value.location.x / width : 0
                        Task { await viewModel.setVolume(fraction) }
                    }
                    .onEnded { _ in isDragging = false }
            )
        }
        .frame(height: Self.hitHeight)
        .animation(.spring(duration: 0.3, bounce: 0), value: isDragging)
    }
}

#if DEBUG
#Preview("Volume") {
    let viewModel = MusicPreviewSupport.outputViewModel()
    MusicVolumeBar(viewModel: viewModel)
        .padding()
        .frame(width: 380)
        .background(.black)
        .task { await viewModel.observe() }
}
#endif
