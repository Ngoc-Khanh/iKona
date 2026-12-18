import Foundation
@testable import IKonaPresentation
import Testing

@MainActor
@Suite("Localization")
struct LocalizationTests {
    @Test("the package ships English and Vietnamese")
    func localizations() {
        #expect(Set(Bundle.module.localizations).isSuperset(of: ["en", "vi"]))
    }

    @Test("strings resolve in Vietnamese")
    func vietnamese() throws {
        let path = try #require(Bundle.module.path(forResource: "vi", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        #expect(String(localized: "Quit iKona", bundle: bundle) == "Thoát iKona")
        #expect(String(localized: "Dismiss", bundle: bundle) == "Đóng")
        #expect(String(localized: "\(42)%", bundle: bundle) == "42%")
        #expect(String(localized: "Music", bundle: bundle) == "Nhạc")
        #expect(String(localized: "Shuffle", bundle: bundle) == "Trộn bài")
        #expect(String(localized: "Sound Output", bundle: bundle) == "Đầu ra âm thanh")
        #expect(String(localized: "Volume", bundle: bundle) == "Âm lượng")
        #expect(String(localized: "Lock Screen", bundle: bundle) == "Màn hình khoá")
        #expect(String(localized: "Quick Peek", bundle: bundle) == "Xem nhanh")
        #expect(String(localized: "Show media keys", bundle: bundle) == "Hiện phím media")
        #expect(String(localized: "Version \("1.0.0 (1)")", bundle: bundle) == "Phiên bản 1.0.0 (1)")
        #expect(String(localized: "Battery", bundle: bundle) == "Pin")
        #expect(String(localized: "Soon", bundle: bundle) == "Sắp có")
        #expect(String(localized: "Coming in a future update.", bundle: bundle) == "Sẽ có trong một bản cập nhật sắp tới.")
        #expect(String(localized: "Sound", bundle: bundle) == "Âm thanh")
        #expect(String(localized: "Display", bundle: bundle) == "Màn hình")
        #expect(String(localized: "Low Power Mode", bundle: bundle) == "Nguồn điện thấp")
        #expect(String(localized: "\("2 giờ") remaining", bundle: bundle) == "Còn 2 giờ")
        #expect(String(localized: "Activities", bundle: bundle) == "Hoạt động")
        #expect(String(localized: "System Keys", bundle: bundle) == "Phím hệ thống")
        #expect(String(localized: "Startup and language.", bundle: bundle) == "Khởi động và ngôn ngữ.")
        #expect(String(localized: "About", bundle: bundle) == "Giới thiệu")
        #expect(String(localized: "Check for Updates", bundle: bundle) == "Kiểm tra cập nhật")
        #expect(String(localized: "Version \("1.1.0") is available.", bundle: bundle) == "Có phiên bản 1.1.0.")
    }
}
