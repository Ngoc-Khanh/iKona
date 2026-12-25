@testable import IKonaInfrastructure
import Testing

@Suite("TappedBundleIDs")
struct TappedBundleIDsTests {
    @Test("taps the app and the helper a browser plays from")
    func helper() {
        #expect(TappedBundleIDs.of("com.google.Chrome") == ["com.google.Chrome", "com.google.Chrome.helper"])
    }

    @Test("Safari also plays from WebKit's process")
    func safari() {
        #expect(TappedBundleIDs.of("com.apple.Safari").contains("com.apple.WebKit.GPU"))
        #expect(!TappedBundleIDs.of("com.apple.Music").contains("com.apple.WebKit.GPU"))
    }
}
