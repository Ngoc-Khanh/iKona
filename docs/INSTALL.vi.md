# Cài đặt iKona

iKona cần máy Mac chip Apple silicon chạy macOS 27.2 trở lên.

iKona được nhà phát triển ký nhưng chưa được Apple công chứng (notarize). Khi tải về, macOS
chặn những app như vậy, kể cả phần trợ giúp nhỏ iKona dùng để đọc bài đang phát. Vì vậy mỗi phiên bản
cần chạy một lệnh Terminal trước lần mở đầu tiên. Cài đặt và các quyền đã cấp được giữ nguyên giữa các
phiên bản.

## Cài đặt

1. Mở file `iKona-<phiên bản>.dmg`.
2. Kéo **iKona** vào thư mục **Applications**.
3. Đẩy (eject) ổ đĩa ảo ra.

## Mở lần đầu

1. Mở **Terminal** (Applications → Utilities → Terminal).
2. Dán hai dòng sau rồi nhấn Return. Chúng gỡ dấu "tải từ internet" khỏi iKona và mở app:

       xattr -dr com.apple.quarantine /Applications/iKona.app
       open /Applications/iKona.app

iKona không có biểu tượng trên Dock. App nằm trên thanh menu (biểu tượng chiếc lá) và trong
"hòn đảo" ở mép trên màn hình.

Nếu lỡ mở iKona trước và macOS báo "Không mở được", hãy bấm **Xong** rồi chạy lệnh. Hướng dẫn này
dùng lệnh thay cho **Vẫn mở** trong Cài đặt hệ thống, vì lệnh là cách đã được kiểm tra để bỏ chặn cả
iKona lẫn phần đọc bài đang phát.

## Quyền truy cập

iKona chỉ xin từng quyền khi lần đầu cần đến:

| Quyền                 | Khi nào được hỏi                                              | Dùng để                             |
| --------------------- | ------------------------------------------------------------- | ----------------------------------- |
| Trợ năng              | Bạn bấm Cho phép… trong Cài đặt → Nhạc                        | Hiện phím media trong hòn đảo       |
| Ghi âm thanh hệ thống | Có nhạc khi đang bật Cài đặt → Nhạc → Các vạch chuyển động theo nhạc | Cho sóng nhạc chuyển động theo tiếng |
| Tự động hoá           | Lần đầu bấm Trộn bài với Music hoặc Spotify                   | Đọc và đổi chế độ trộn bài          |
| Lịch                  | Bạn bấm Cho phép… ở trang lịch hoặc trong Cài đặt → Lịch      | Hiện sự kiện của bạn, chỉ đọc       |

Bạn có thể xem lại các quyền này bất cứ lúc nào trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật.

## Cập nhật

1. Thoát iKona từ biểu tượng trên thanh menu.
2. Mở file DMG mới, kéo iKona vào Applications và chọn **Thay thế**.
3. Chạy lại hai dòng Terminal ở phần [Mở lần đầu](#mở-lần-đầu). Cài đặt và các quyền đã cấp vẫn
   được giữ.

Nếu sau khi cập nhật macOS lại hỏi quyền Trợ năng, hãy tắt rồi bật lại iKona trong
Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng.

## Gỡ cài đặt

1. Thoát iKona. Nếu đang bật Mở iKona khi bật máy Mac, hãy tắt nó trong Cài đặt của iKona trước.
2. Chuyển `/Applications/iKona.app` vào Thùng rác.
3. Tuỳ chọn, xoá cài đặt của app: `defaults delete dev.ngockhanh.iKona`
4. Tuỳ chọn, xoá iKona khỏi danh sách Trợ năng trong Cài đặt hệ thống → Quyền riêng tư & Bảo mật.

## Kiểm tra file tải về

Mỗi file DMG đi kèm một file `.sha256`. Để kiểm tra bản bạn tải về còn nguyên vẹn:

    shasum -a 256 -c iKona-<phiên bản>.dmg.sha256
