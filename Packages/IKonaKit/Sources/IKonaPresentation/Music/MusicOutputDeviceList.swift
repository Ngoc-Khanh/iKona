import IKonaDomain
import SwiftUI

/// The output devices as a row of chips; the current one is lit. Centred when they fit, scrolling
/// sideways when they do not.
struct MusicOutputDeviceList: View {
    private static let spacing: CGFloat = 6

    @State private var viewModel: MusicOutputViewModel

    init(viewModel: MusicOutputViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            chips
            ScrollView(.horizontal) { chips }
                .scrollIndicators(.never)
                .mask {
                    LinearGradient(
                        stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.06),
                                .init(color: .black, location: 0.94), .init(color: .clear, location: 1)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Output Devices", bundle: .module))
    }

    private var chips: some View {
        HStack(spacing: Self.spacing) {
            ForEach(viewModel.devices) { device in
                chip(for: device, isCurrent: device.id == viewModel.currentDevice?.id)
            }
        }
    }

    private func chip(for device: AudioOutputDevice, isCurrent: Bool) -> some View {
        Button {
            Task { await viewModel.select(device) }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: MusicOutputSymbol.device(device.transport))
                    .font(.system(size: 11, weight: .semibold))
                Text(verbatim: device.name)
                    .font(.system(size: 11.5, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(.white.opacity(isCurrent ? 1 : 0.6))
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background(Capsule().fill(.white.opacity(isCurrent ? 0.2 : 0.08)))
            .contentShape(Capsule())
        }
        .buttonStyle(MusicPressButtonStyle())
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .animation(.easeOut(duration: 0.2), value: isCurrent)
    }
}

#if DEBUG
#Preview("Output devices") {
    let viewModel = MusicPreviewSupport.outputViewModel()
    MusicOutputDeviceList(viewModel: viewModel)
        .frame(width: 258, height: 46)
        .padding()
        .background(.black)
        .task { await viewModel.observe() }
}
#endif
