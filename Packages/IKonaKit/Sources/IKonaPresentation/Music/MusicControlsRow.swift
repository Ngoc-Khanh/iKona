import IKonaDomain
import SwiftUI

/// The player's bottom row: play/pause at the island's centre with previous and next a fixed step to
/// either side, the accessory chosen in Settings at the start and the sound output button at the end.
/// While the output is open the transport buttons give way to the output devices.
public struct MusicControlsRow: View {
    static let height: CGFloat = 46
    /// Puts the skip glyphs' ink 75 pt from the centre: `backward.fill` draws about 1 pt left of its frame.
    public static let transportStep: CGFloat = 74
    /// Side buttons sit 21 pt in from the row, 42 pt from the island's edge.
    private static let sideCell: CGFloat = 42
    private static let skipSymbolSize: CGFloat = 18
    private static let playSymbolSize: CGFloat = 29
    private static let sideSymbolSize: CGFloat = 18

    @State private var viewModel: MusicViewModel
    @State private var outputViewModel: MusicOutputViewModel
    @Binding private var isShowingOutput: Bool
    private let inactiveSideColor: Color
    private let transportStep: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// `inactiveSideColor` is for a side button that is off; the default suits the black island. A narrower
    /// player brings the skip buttons closer with `transportStep`.
    public init(
        viewModel: MusicViewModel, outputViewModel: MusicOutputViewModel, isShowingOutput: Binding<Bool>,
        inactiveSideColor: Color = .gray.opacity(0.8), transportStep: CGFloat = Self.transportStep
    ) {
        _viewModel = State(initialValue: viewModel)
        _outputViewModel = State(initialValue: outputViewModel)
        _isShowingOutput = isShowingOutput
        self.inactiveSideColor = inactiveSideColor
        self.transportStep = transportStep
    }

    public var body: some View {
        ZStack {
            HStack(spacing: 0) {
                accessoryButton.frame(width: Self.sideCell)
                Spacer(minLength: 0)
                outputButton.frame(width: Self.sideCell)
            }
            if isShowingOutput {
                MusicOutputDeviceList(viewModel: outputViewModel)
                    .padding(.horizontal, Self.sideCell + 4)
                    .transition(MusicRowSwap.transition(reduceMotion: reduceMotion))
            } else {
                transport
                    .transition(MusicRowSwap.transition(reduceMotion: reduceMotion))
            }
        }
        .frame(height: Self.height)
    }

    private var transport: some View {
        HStack(spacing: 0) {
            button(label: "Previous Track", action: { await viewModel.previousTrack() }) {
                Image(systemName: "backward.fill").font(.system(size: Self.skipSymbolSize, weight: .semibold))
            }
            button(label: viewModel.isPlaying ? "Pause" : "Play", action: { await viewModel.togglePlayPause() }) {
                MusicPlayPauseSymbol(isPlaying: viewModel.isPlaying, size: Self.playSymbolSize)
            }
            button(label: "Next Track", action: { await viewModel.nextTrack() }) {
                Image(systemName: "forward.fill").font(.system(size: Self.skipSymbolSize, weight: .semibold))
            }
        }
        .disabled(viewModel.nowPlaying == nil)
    }

    /// Hidden while the playing app reports no mode for it, as browsers do.
    @ViewBuilder
    private var accessoryButton: some View {
        switch viewModel.isAccessoryAvailable ? viewModel.accessory : .none {
        case .none:
            Color.clear
        case .shuffle:
            sideButton(
                label: "Shuffle",
                symbol: "shuffle",
                isActive: viewModel.shuffleMode == .on,
                action: { await viewModel.toggleShuffle() }
            )
            .accessibilityValue(Text(viewModel.shuffleMode == .on ? "On" : "Off", bundle: .module))
        case .repeat:
            sideButton(
                label: "Repeat",
                symbol: viewModel.repeatMode == .one ? "repeat.1" : "repeat",
                isActive: viewModel.repeatMode == .all || viewModel.repeatMode == .one,
                action: { await viewModel.cycleRepeat() }
            )
            .accessibilityValue(Text(repeatValue, bundle: .module))
        }
    }

    private var repeatValue: LocalizedStringKey {
        switch viewModel.repeatMode {
        case .all: "All"
        case .one: "One"
        case .off, nil: "Off"
        }
    }

    private var outputButton: some View {
        sideButton(
            label: isShowingOutput ? "Hide Sound Output" : "Sound Output",
            symbol: isShowingOutput
                ? "xmark"
                : MusicOutputSymbol.button(device: outputViewModel.currentDevice, volume: outputViewModel.volume),
            isActive: isShowingOutput,
            action: {
                withAnimation(MusicRowSwap.animation(reduceMotion: reduceMotion)) { isShowingOutput.toggle() }
            }
        )
    }

    private func sideButton(
        label: LocalizedStringKey,
        symbol: String,
        isActive: Bool,
        action: @escaping () async -> Void
    ) -> some View {
        SideButton(
            label: label, symbol: symbol, isActive: isActive, size: Self.sideSymbolSize,
            inactiveColor: inactiveSideColor, action: action
        )
    }

    private func button(
        label: LocalizedStringKey,
        action: @escaping () async -> Void,
        @ViewBuilder icon: () -> some View
    ) -> some View {
        Button {
            Task { await action() }
        } label: {
            icon().foregroundStyle(.white)
        }
        .buttonStyle(MusicControlButtonStyle())
        .accessibilityLabel(Text(label, bundle: .module))
        .frame(width: transportStep, height: Self.height)
    }
}

/// A smaller symbol button for the row's ends: `inactiveColor` while off, white while on, faint while disabled.
private struct SideButton: View {
    let label: LocalizedStringKey
    let symbol: String
    let isActive: Bool
    let size: CGFloat
    let inactiveColor: Color
    let action: () async -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button {
            Task { await action() }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .medium))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(foreground)
        }
        .buttonStyle(MusicControlButtonStyle())
        .accessibilityLabel(Text(label, bundle: .module))
        .animation(.easeOut(duration: 0.2), value: isActive)
    }

    private var foreground: Color {
        guard isEnabled else { return .white.opacity(0.2) }
        return isActive ? .white : inactiveColor
    }
}

/// Pause and play stacked: the one shown springs up a moment after the other shrinks away.
private struct MusicPlayPauseSymbol: View {
    private static let hiddenScale: CGFloat = 0.25

    let isPlaying: Bool
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            symbol("pause.fill", isShown: isPlaying)
            symbol("play.fill", isShown: !isPlaying)
        }
        .font(.system(size: size, weight: .medium))
    }

    private func symbol(_ name: String, isShown: Bool) -> some View {
        Image(systemName: name)
            .opacity(isShown ? 1 : 0)
            .scaleEffect(isShown || reduceMotion ? 1 : Self.hiddenScale)
            .animation(animation(isShown: isShown), value: isShown)
    }

    private func animation(isShown: Bool) -> Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        return isShown ? .spring(duration: 0.35, bounce: 0.3).delay(0.1) : .spring(duration: 0.3, bounce: 0)
    }
}

/// Shrinks and dims a button while it is pressed.
struct MusicPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.85 : 1)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .animation(IslandAnimation.press(reduceMotion: false), value: configuration.isPressed)
    }
}

/// How the transport and progress rows trade places with the output rows: the leaving row fades,
/// blurs, rises and shrinks a little while the arriving one settles in.
public enum MusicRowSwap {
    static func animation(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35, bounce: 0.15)
    }

    public static func transition(reduceMotion: Bool) -> AnyTransition {
        if reduceMotion { return .opacity }
        return .modifier(active: SwapEffect(progress: 1), identity: SwapEffect(progress: 0))
    }

    private struct SwapEffect: ViewModifier {
        let progress: CGFloat

        func body(content: Content) -> some View {
            content
                .scaleEffect(x: 1 - 0.125 * progress, y: 1 - 0.05 * progress)
                .offset(y: -12 * progress)
                .blur(radius: 8 * progress)
                .opacity(1 - progress)
        }
    }
}
