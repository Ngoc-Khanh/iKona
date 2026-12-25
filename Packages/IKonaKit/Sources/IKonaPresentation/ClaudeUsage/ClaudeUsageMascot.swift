import IKonaDomain
import IKonaApplication
import SwiftUI

/// The bundled still shown until downloaded artwork is available.
struct ClaudeUsageMascot: View {
    nonisolated enum Pose: Equatable, Sendable {
        case working
        case tired
        case sleeping
    }

    let pose: Pose
    let height: CGFloat

    var body: some View {
        Image("clawd", bundle: .module)
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .opacity(pose == .sleeping ? 0.5 : 1)
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Bundled mascot") {
    ClaudeUsageMascot(pose: .working, height: 22)
        .padding()
        .background(.black)
}
#endif
