import IKonaDomain
import SwiftUI

struct MonitorChartPlot {
    let series: MonitorChartSeries
    let tint: Color
    let dash: [CGFloat]

    init(metric: MonitorMetric, history: [MonitorReading], upload: Bool = false) {
        switch metric {
        case .cpu:
            series = MonitorChartSeries(readings: history, stamp: \.cpuSample) { metric.fraction($0) }
        case .memory:
            series = MonitorChartSeries(readings: history, stamp: \.memorySample) { metric.fraction($0) }
        default:
            series = MonitorChartSeries(readings: history, stamp: \.networkSample) { row in
                upload ? row.network?.uploadBytesPerSecond : row.network?.downloadBytesPerSecond
            }
        }
        tint = metric == .network ? .white.opacity(upload ? 0.7 : 1) : metric.tint
        dash = upload ? [5, 3] : []
    }
}

struct MonitorHistoryChart: View {
    enum Scale { case percent, network }
    let plots: [MonitorChartPlot]
    let scale: Scale
    let displaysAxes: Bool

    private var upperBound: Double {
        guard scale == .network else { return 1 }
        let peak = plots.flatMap { $0.series.segments }.joined().map(\.value).max() ?? 0
        let unit = MonitorValueFormat.bytesPerKibibyte
        return max(unit, ceil(peak / unit) * unit)
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            HStack(spacing: 5) {
                if displaysAxes {
                    VStack(alignment: .trailing) {
                        Text(verbatim: axisValue(upperBound))
                        Spacer(minLength: 0)
                        Text(verbatim: axisValue(0))
                    }
                }
                plot.frame(height: displaysAxes ? 48 : 17)
            }
            if displaysAxes {
                HStack {
                    Text("60 s ago", bundle: .module)
                    Spacer()
                    Text("Latest sample", bundle: .module)
                }
            }
        }
        .font(.system(size: 10, weight: .medium))
        .monospacedDigit()
        .foregroundStyle(.white.opacity(0.65))
        .accessibilityHidden(true) // Native labeled summaries precede the plot.
    }

    private var plot: some View {
        let latest = plots.compactMap(\.series.latest).max()
        let maximum = upperBound
        return Canvas { context, size in
            let area = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
            guard area.width > 0, area.height > 0 else { return }
            if displaysAxes {
                let baseline = Path { path in
                    path.move(to: CGPoint(x: area.minX, y: area.maxY))
                    path.addLine(to: CGPoint(x: area.maxX, y: area.maxY))
                }
                context.stroke(baseline, with: .color(.white.opacity(0.18)), lineWidth: 1)
            }
            guard let latest else { return }
            let start = latest.addingTimeInterval(-MonitorChartSeries.window)
            for plot in plots {
                let stroke = StrokeStyle(lineWidth: displaysAxes ? 2 : 1.5, lineCap: .round,
                                         lineJoin: .round, dash: plot.dash)
                for segment in plot.series.segments {
                    let positions = segment.filter { !($0.sampledAt < start) }.map { point in
                        CGPoint(x: area.minX + area.width * (point.sampledAt.timeIntervalSince(start) / MonitorChartSeries.window),
                                y: area.maxY - area.height * min(1, max(0, point.value / maximum)))
                    }
                    guard let first = positions.first else { continue }
                    if positions.count == 1 {
                        let marker = CGRect(x: first.x - 1.5, y: first.y - 1.5, width: 3, height: 3)
                        let path = plot.dash.isEmpty ? Path(ellipseIn: marker) : Path(marker)
                        context.fill(path, with: .color(plot.tint))
                    } else {
                        let path = Path { path in
                            path.addLines(positions)
                        }
                        context.stroke(path, with: .color(plot.tint), style: stroke)
                    }
                }
            }
        }
    }

    private func axisValue(_ value: Double) -> String {
        scale == .network ? MonitorValueFormat.rate(value) : MonitorValueFormat.percent(value)
    }
}

#if DEBUG
#Preview("Monitor history") {
    MonitorHistoryChart(plots: [MonitorChartPlot(metric: .cpu, history: MonitorPreview.history)],
                        scale: .percent, displaysAxes: true)
        .frame(width: 400)
        .padding(18)
        .background(.black)
}
#endif
