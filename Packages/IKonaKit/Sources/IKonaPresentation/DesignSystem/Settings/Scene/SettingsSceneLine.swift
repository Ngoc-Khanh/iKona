import SwiftUI

/// A line of text in a picture.
public struct SettingsSceneLine: View {
    private let width: CGFloat
    private let opacity: Double

    public init(width: CGFloat, opacity: Double = 0.85) {
        self.width = width
        self.opacity = opacity
    }

    public var body: some View {
        Capsule().fill(.white.opacity(opacity)).frame(width: width, height: 3.5)
    }
}

#Preview {
    SettingsScene(alignment: .center) { SettingsSceneLine(width: 40) }.padding()
}
