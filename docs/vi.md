# TrackFlow · Tiếng Việt

[English](../README.md) · Tiếng Việt · [简体中文](zh-Hans.md) · [日本語](ja.md)

Tiện ích trên thanh menu macOS để đổi tab, điều khiển cửa sổ và gán phím tắt bằng trackpad.

![Giao diện TrackFlow](vi.png)

## Cài đặt

1. [Tải bản Universal](https://github.com/vudx6597/TrackFlow/releases/latest), mở DMG hoặc giải nén ZIP và kéo TrackFlow.app vào Ứng dụng. Bản phát hành dành cho macOS 14 trở lên, tự ký và chưa được Apple công chứng. Nếu macOS chặn, bạn có thể [tự biên dịch](../README.md#build-from-source).
2. Mở TrackFlow. Bấm biểu tượng bàn tay trên thanh menu để mở lại cài đặt. Vào **Cài đặt → Ngôn ngữ** để đổi ngôn ngữ.
3. Thoát Multitouch nếu đang chạy. Vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Trợ năng** và bật TrackFlow. Nếu quyền chưa có hiệu lực, thoát rồi mở lại app.
4. Thử tại vùng xem trước. Bật **Thực thi cử chỉ** rồi chuyển sang trình duyệt có hai tab trống. Thả tay để thực hiện.

## Cử chỉ mặc định

| Cử chỉ | Trình duyệt | Ứng dụng khác |
|---|---|---|
| Chạm một ngón ở góc trên phải | Mở tab | — |
| Chạm ba ngón | Thanh địa chỉ (⌘L) | — |
| Vuốt ba ngón sang trái / phải | Tab tiếp theo / trước | — |
| Vuốt ba ngón xuống | Đóng tab | — |
| Chạm bốn ngón | Bật/tắt toàn màn hình | Bật/tắt toàn màn hình |
| Đặt bốn ngón, nhấc ba rồi vuốt ngón còn lại xuống | **Thoát ứng dụng** (có xác nhận) | — |

Trình duyệt gồm Safari, Chrome, Arc, Dia, Brave, Edge, Firefox, Vivaldi, Opera, Orion, Zen và Chromium, kể cả bản beta.

**Lưu ý** Lệnh thoát chỉ áp dụng cho ứng dụng đang dùng và khi con trỏ nằm trên cửa sổ của nó. Trước khi thoát, một thông báo có nút **Huỷ** hiện trong 1,5 giây; chạm lại trackpad cũng huỷ. Terminal, Xcode, VS Code… không bao giờ bị thoát; đổi danh sách tại **Cài đặt → Không bao giờ thoát**. Khi nâng cấp từ 1.0 hoặc 1.1, quy tắc cũ được giữ nguyên, trừ hai mặc định cũ dễ gây nhầm (bị gỡ kể cả khi bạn tự đặt): vuốt ba ngón xuống để thoát app và ⌘L ngoài trình duyệt.

Bấm **Thêm cử chỉ**, chọn số ngón, cử chỉ, phạm vi (**Mọi ứng dụng**, **Trình duyệt** hoặc một ứng dụng cụ thể; **Ứng dụng khác…** để chọn app bất kỳ) và thao tác. Quy tắc của từng ứng dụng được ưu tiên, sau đó đến trình duyệt, rồi mới đến mọi ứng dụng. Để ghi phím riêng, chọn **Phím tắt riêng → Ghi phím** và nhấn tổ hợp có phím bổ trợ. Giữ từ 0,55 giây để nhận thao tác nhấn giữ. Thay đổi được lưu tự động. **Xuất cấu hình…** và **Nhập cấu hình…** lưu và nạp toàn bộ thiết lập dưới dạng JSON.

Quy tắc trùng với cử chỉ của macOS được đánh dấu màu cam; đổi một trong hai cấu hình. TrackFlow tự kết nối lại khi cắm, rút trackpad hoặc khi máy thức dậy; dùng **Kết nối lại** nếu vẫn ngừng phản hồi. Khi báo lỗi, chọn **Cài đặt → Sao chép chẩn đoán** và dán kết quả. App xử lý cục bộ, dùng framework riêng của macOS và đã thử trên trackpad tích hợp với macOS 26.7.3. Chưa xác minh trackpad rời.

## Đo CPU và RAM

Phần nhận diện cử chỉ và công cụ đo viết bằng C. Swift/AppKit đảm nhiệm giao diện và thực thi lệnh. Không cần Python. Trong thư mục mã nguồn, chạy `./compare.sh 15` để đo các tiến trình TrackFlow và Multitouch đang chạy trong 15 giây. Mỗi PID được báo riêng. Đóng cửa sổ cài đặt để đo riêng phần nền.
