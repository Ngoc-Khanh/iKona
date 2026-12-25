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
        #expect(String(localized: "Song name", bundle: bundle) == "Tên bài hát")
        #expect(String(localized: "Warn at", bundle: bundle) == "Cảnh báo ở mức")
        #expect(String(localized: "Version \("1.0.0 (1)")", bundle: bundle) == "Phiên bản 1.0.0 (1)")
        #expect(String(localized: "Battery", bundle: bundle) == "Pin")
        #expect(String(localized: "Low Power Mode enabled", bundle: bundle) == "Đã bật Nguồn điện thấp")
        #expect(String(localized: "\("2 giờ") remaining", bundle: bundle) == "Còn 2 giờ")
        #expect(String(localized: "On the Island", bundle: bundle) == "Trên island")
        #expect(String(localized: "\("1,5") s", bundle: bundle) == "1,5 giây")
        #expect(String(localized: "Startup and language.", bundle: bundle) == "Khởi động và ngôn ngữ.")
        #expect(String(localized: "About", bundle: bundle) == "Giới thiệu")
        #expect(String(localized: "Check for Updates", bundle: bundle) == "Kiểm tra cập nhật")
        #expect(String(localized: "Version \("1.1.0") is available.", bundle: bundle) == "Có phiên bản 1.1.0.")
        #expect(String(localized: "Calendar", bundle: bundle) == "Lịch")
        #expect(String(localized: "in \("12 phút")", bundle: bundle) == "12 phút nữa")
        #expect(String(localized: "Show Claude Usage", bundle: bundle) == "Hiện Claude Usage")
        #expect(String(localized: "Weekly · \("Fable")", bundle: bundle) == "Hằng tuần · Fable")
        #expect(String(localized: "Resets at \("5:40")", bundle: bundle) == "Reset lúc 5:40")
        #expect(String(localized: "Done for today", bundle: bundle) == "Đã xong hôm nay")
    }
}
