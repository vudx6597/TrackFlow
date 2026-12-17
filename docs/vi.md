# TrackFlow · Tiếng Việt

[English](../README.md) · Tiếng Việt · [简体中文](zh-Hans.md) · [日本語](ja.md)

Tiện ích trên thanh menu macOS để đổi tab, điều khiển cửa sổ và gán phím tắt bằng trackpad.

![Giao diện TrackFlow](vi.png)

## Cài đặt

1. [Tải bản Apple Silicon](https://github.com/vudx6597/TrackFlow/releases/latest), giải nén và kéo TrackFlow.app vào Ứng dụng. Bản phát hành dành cho macOS 14 trở lên, ký ad hoc và chưa được Apple công chứng. Nếu macOS chặn, bạn có thể [tự biên dịch](../README.md#build-from-source).
2. Mở TrackFlow. Bấm biểu tượng bàn tay trên thanh menu để mở lại cài đặt. Vào **Cài đặt → Ngôn ngữ** để đổi ngôn ngữ.
3. Thoát Multitouch nếu đang chạy. Vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng** và bật TrackFlow. Nếu quyền chưa có hiệu lực, thoát rồi mở lại app.
4. Thử tại vùng xem trước. Bật **Thực thi cử chỉ** rồi chuyển sang Safari hoặc Chrome có hai tab trống. Thả tay để thực hiện.

## Cử chỉ mặc định

| Cử chỉ | Safari / Chrome | Ứng dụng khác |
|---|---|---|
| Chạm một ngón ở góc trên phải | Mở tab | — |
| Chạm ba ngón | ⌘L | ⌘L |
| Vuốt ba ngón sang trái / phải | Tab tiếp theo / trước | — |
| Vuốt ba ngón xuống | Đóng tab | **Thoát ứng dụng dưới con trỏ** |
| Chạm bốn ngón | Bật/tắt toàn màn hình | Bật/tắt toàn màn hình |
| Đặt bốn ngón, nhấc ba rồi vuốt ngón còn lại xuống | **Thoát ứng dụng dưới con trỏ** | — |

**Lưu ý** Hai thao tác in đậm có thể thoát cả ứng dụng, kể cả khi con trỏ nằm trên cửa sổ khác. Chọn **Xoá quy tắc** để gỡ từng lệnh thoát. Quy tắc riêng cho Safari và Chrome được ưu tiên. Chọn **Tắt cho trình duyệt** để chặn quy tắc chung trong hai trình duyệt này.

Bấm **Thêm cử chỉ**, chọn số ngón, cử chỉ, ứng dụng và thao tác. Bấm **Thêm** để lưu. Để ghi phím riêng, chọn **Phím tắt riêng → Ghi phím** và nhấn tổ hợp có phím bổ trợ. Giữ từ 0,55 giây để nhận thao tác nhấn giữ. Thay đổi được lưu tự động.

Nếu cử chỉ trùng với macOS, đổi một trong hai cấu hình. Dùng **Kết nối lại** nếu trackpad ngừng phản hồi. App xử lý cục bộ, dùng framework riêng của macOS và đã thử trên trackpad tích hợp với macOS 26.7.3. Chưa xác minh trackpad rời.

## Đo CPU và RAM

Phần nhận diện cử chỉ và công cụ đo viết bằng C. Swift/AppKit đảm nhiệm giao diện và thực thi lệnh. Không cần Python. Trong thư mục mã nguồn, chạy `./compare.sh 15` để đo các tiến trình TrackFlow và Multitouch đang chạy trong 15 giây. Mỗi PID được báo riêng. Đóng cửa sổ cài đặt để đo riêng phần nền.
