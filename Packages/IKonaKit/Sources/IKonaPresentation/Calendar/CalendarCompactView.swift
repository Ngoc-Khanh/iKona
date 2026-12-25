import IKonaDomain
import SwiftUI

enum CalendarCompactMetrics {
    /// What the line below takes, and the room it adds on each side.
    static let peekHeight: CGFloat = 44
    static let peekSideRoom: CGFloat = 18
}

/// One side of the compact island: today's date, or the time to the next event and, once it is on, how much
/// of it has passed.
struct CalendarCompactView: View {
    @State var viewModel: CalendarViewModel
    let edge: HorizontalEdge
    @Environment(\.islandHasNotch) private var hasNotch

    var body: some View {
        let isLeading = edge == .leading
        // Hugs the notch; on a pill, which has none, it stays at the outer edge.
        let alignment: Alignment = isLeading == hasNotch ? .trailing : .leading
        Color.clear.overlay(alignment: alignment) {
            if let snapshot = viewModel.upcoming, let event = snapshot.event {
                content(event, now: snapshot.now)
                    .padding(isLeading ? .trailing : .leading, hasNotch ? IslandSpacing.notchInset : 0)
                    .islandEntranceStep(isLeading ? 0 : 1)
            }
        }
    }

    @ViewBuilder
    private func content(_ event: CalendarEvent, now: Date) -> some View {
        if edge == .leading {
            CalendarDateTile(day: Calendar.current.component(.day, from: now))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: event.title))
                .accessibilityValue(Text(verbatim: CalendarFormat.distance(event, now: now)))
        } else if event.isOngoing(at: now) {
            CalendarProgressRing(progress: event.progress(at: now), tint: event.color.legible.color)
                .accessibilityHidden(true)
        } else {
            Text(verbatim: CalendarFormat.compactMinutes(event.minutesUntilStart(from: now)))
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(event.color.textColor)
                .fixedSize()
                .accessibilityHidden(true)
        }
    }
}

/// How much of the event has passed.
private struct CalendarProgressRing: View {
    private static let lineWidth: CGFloat = 2.5
    let progress: Double
    let tint: Color

    var body: some View {
        ZStack {
            Circle().inset(by: Self.lineWidth / 2).stroke(tint.opacity(0.28), lineWidth: Self.lineWidth)
            Circle().inset(by: Self.lineWidth / 2)
                .trim(from: 0, to: progress)
                .stroke(tint, style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 16, height: 16)
    }
}

/// The event's name below the compact island while the pointer is on it.
struct CalendarPeekView: View {
    @State var viewModel: CalendarViewModel
    @Environment(\.islandHoverRegion) private var hoverRegion
    @Environment(\.isIslandContentVisible) private var isVisible
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isPeeking = isVisible && hoverRegion != nil && viewModel.upcoming?.event != nil
        ZStack {
            if isPeeking, let snapshot = viewModel.upcoming, let event = snapshot.event {
                HStack(spacing: 6) {
                    Text(verbatim: event.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .truncationMode(.tail)
                    Text(verbatim: CalendarFormat.distance(event, now: snapshot.now))
                        .font(.system(size: 13, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.6))
                        .fixedSize()
                }
                .lineLimit(1)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.blurReplace)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: CalendarCompactMetrics.peekHeight)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.3, bounce: 0), value: isPeeking)
        .islandCompactExtent(isPeeking ? .init(
            leading: CalendarCompactMetrics.peekSideRoom, trailing: CalendarCompactMetrics.peekSideRoom,
            bottom: CalendarCompactMetrics.peekHeight
        ) : .zero)
    }
}

#if DEBUG
#Preview("Compact — before and during") {
    VStack {
        ForEach([12.0, -10], id: \.self) { minutes in
            let viewModel = CalendarPreviewSupport.viewModel(minutes: minutes)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    CalendarCompactView(viewModel: viewModel, edge: .leading)
                    Color.clear.frame(width: 220)
                    CalendarCompactView(viewModel: viewModel, edge: .trailing)
                }
                .frame(height: 38)
                CalendarPeekView(viewModel: viewModel)
            }
            .frame(width: 332)
            .background(.black)
            .environment(\.isIslandContentVisible, true)
            .environment(\.islandHoverRegion, .leading)
            .task { await viewModel.observe() }
        }
    }
    .padding()
}
#endif
