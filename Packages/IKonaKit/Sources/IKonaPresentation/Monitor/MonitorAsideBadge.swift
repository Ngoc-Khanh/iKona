import IKonaDomain
import SwiftUI

/// Monitor in the droplet: the CPU load read last. It does not observe, so nothing is sampled.
struct MonitorAsideBadge: View {
    @State var viewModel: MonitorViewModel

    var body: some View {
        IslandProgressRing(fraction: MonitorMetric.cpu.fraction(viewModel.lastCPUReading), tint: MonitorMetric.cpu.tint)
            .overlay {
                Image(systemName: "waveform.path")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
    }
}

#if DEBUG
#Preview("Monitor aside badge") {
    let model = MonitorPreview.viewModel()
    MonitorAsideBadge(viewModel: model)
        .padding()
        .background(.black)
        .task { await model.observe() }
}
#endif
