import IKonaDomain
import IKonaApplication
import SwiftUI

extension ClaudeUsageLevel {
    /// Blue, then yellow and red as a limit comes close, like Claude's own meters.
    var color: Color {
        switch self {
        case .normal: Color(red: 0.25, green: 0.49, blue: 0.86)
        case .elevated: .yellow
        case .critical, .exhausted: .red
        }
    }
}

/// The highest limit as a ring, with an exclamation mark once it is used up.
struct ClaudeUsageRing: View {
    private let fraction: Double?
    private let level: ClaudeUsageLevel
    private let diameter: CGFloat
    private let lineWidth: CGFloat
    private let showsExhaustedMark: Bool

    init(fraction: Double?, level: ClaudeUsageLevel, diameter: CGFloat = 16, lineWidth: CGFloat = 2.25,
         showsExhaustedMark: Bool = true) {
        self.fraction = fraction
        self.level = level
        self.diameter = diameter
        self.lineWidth = lineWidth
        self.showsExhaustedMark = showsExhaustedMark
    }

    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.25), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction ?? 0)
                .stroke(level.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if level == .exhausted, showsExhaustedMark {
                Image(systemName: "exclamationmark")
                    .font(.system(size: 8, weight: .heavy))
                    .foregroundStyle(level.color)
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement()
        .accessibilityLabel(Text("Claude Usage", bundle: .module))
        .accessibilityValue(Text(verbatim: fraction.map(ClaudeUsageFormat.percentText) ?? "–"))
    }
}

#if DEBUG
#Preview("Ring states") {
    HStack(spacing: 16) {
        ForEach([nil, 0.46, 0.8, 0.93, 1], id: \.self) { fraction in
            ClaudeUsageRing(fraction: fraction, level: ClaudeUsageLevel(used: fraction ?? 0))
        }
    }
    .padding()
    .background(.black)
}
#endif
