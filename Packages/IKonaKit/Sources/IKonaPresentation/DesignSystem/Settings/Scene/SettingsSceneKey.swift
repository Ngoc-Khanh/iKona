import SwiftUI

/// A key cap in a picture.
public struct SettingsSceneKey: View {
    private let name: String

    /// - Parameter name: a symbol such as "⌘C" that is the same in every language.
    public init(_ name: String) {
        self.name = name
    }

    public var body: some View {
        Text(verbatim: name)
            .font(.system(size: 9.5, weight: .semibold, design: .rounded))
            .foregroundStyle(.black.opacity(0.8))
            .padding(.horizontal, 4)
            .frame(minWidth: 17, minHeight: 17)
            .background(.white, in: .rect(cornerRadius: 4))
            .shadow(color: .black.opacity(0.35), radius: 0, y: 1.5)
    }
}

#Preview {
    SettingsScene(alignment: .center) { HStack { SettingsSceneKey("⌘C"); SettingsSceneKey("⏭") } }.padding()
}
