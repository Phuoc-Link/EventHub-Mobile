# EventHub — Flutter Android

Ứng dụng quản lý và đăng ký sự kiện qua REST API EventHub. App hiện có luồng tài khoản, Khám phá và Chi tiết sự kiện. Application ID Android là `com.example.mobile`, tên hiển thị là **EventHub**.

## Chạy trên Android

Chạy các lệnh Flutter trong thư mục `mobile`. Môi trường phát triển đã dùng Flutter 3.50.1 và Dart 3.14.0. Cài Android SDK và mở một máy ảo Android hoặc kết nối điện thoại có bật gỡ lỗi USB.

1. Ở `backend`, khởi động Laravel bằng `php artisan serve --host=0.0.0.0 --port=8000`. Kiểm tra `GET /up`. Các bước cấu hình MySQL và nạp tài khoản mẫu nằm trong [README backend](../backend/README.md).
2. Ở `mobile`, chạy `flutter pub get` rồi `flutter devices` để xem mã thiết bị.
3. Chạy lệnh dành cho thiết bị đang dùng.

```powershell
# Android Emulator
flutter run --debug --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Điện thoại thật. Thay ví dụ bằng IP LAN của máy chạy backend.
flutter run --debug --dart-define=API_BASE_URL=http://192.168.1.10:8000
```

`API_BASE_URL` là địa chỉ gốc. App thêm `/api/v1`. Bản debug mặc định dùng `http://10.0.2.2:8000` nếu bỏ tham số. Bản release cần URL HTTPS được cấu hình rõ ràng.

Để thử với dữ liệu demo của backend, đăng nhập bằng `user1@eventhub.test` và mật khẩu mẫu ghi trong [phần Dữ liệu demo](../backend/README.md#dữ-liệu-demo). Thử vào Hồ sơ, đóng rồi mở lại app, sau đó bấm **Đăng xuất** và xác nhận.

## APK debug và kiểm tra mã

```powershell
flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:8000
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

APK debug ở `build/app/outputs/flutter-apk/app-debug.apk`. Đặt URL thật của backend khi tạo APK. Quy trình release dùng backend HTTPS ở giai đoạn bàn giao.

| Hiện tượng | Kiểm tra |
|---|---|
| Điện thoại không gọi được API | Điện thoại và máy tính cần cùng mạng. Dùng đúng IP LAN, chạy backend trên `0.0.0.0` và kiểm tra tường lửa cổng 8000. Thử mở `/up` từ trình duyệt của điện thoại. |
| Emulator không kết nối `localhost` | Dùng `10.0.2.2` để truy cập máy chạy emulator. Kiểm tra port backend đúng theo `API_BASE_URL`. |
| Android từ chối HTTP | Manifest chính khai báo `INTERNET`. Bản debug cho phép HTTP local. Bản release dùng HTTPS. |
| Avatar trống | Kiểm tra URL công khai và `APP_URL` ở backend. App hiển thị biểu tượng thay thế khi ảnh thiếu hoặc tải lỗi. |
| Flutter báo thiếu quyền tạo symlink của Windows | Với mục tiêu Android, đặt `$env:FLUTTER_WINDOWS = 'false'` trong phiên PowerShell trước khi chạy `flutter pub get`. |

## Thử Khám phá và Chi tiết sự kiện

1. Đăng nhập và mở **Khám phá**. Danh sách mặc định lấy sự kiện chưa hủy còn ít nhất một buổi chưa kết thúc.
2. Tìm theo tên hoặc địa điểm. Thử **Hôm nay**, **Ngày mai** và **Cuối tuần**, rồi mở **Bộ lọc** để chọn trạng thái và khoảng ngày. Với dữ liệu demo mới, **Đã kết thúc** có sự kiện *Gặp gỡ Cộng đồng* và **Đã hủy** có hai sự kiện.
3. Kéo xuống để làm mới. Khi server còn trang kế tiếp, cuộn tới cuối để tải thêm kết quả với cùng bộ lọc.
4. Mở một thẻ và đổi ngày trong **Lịch trình**. Ngày, giờ, địa điểm, số chỗ và trạng thái ở cuối màn hình đổi theo ngày đã chọn.

`GET /events` gửi `q`, `status`, `start_date`, `end_date` và `page` khi có giá trị. Thẻ hiển thị `representative_schedule` từ API. Ngày của buổi đại diện có thể nằm ngoài khoảng ngày đang lọc. `GET /events/{id}` cung cấp toàn bộ lịch cho màn chi tiết.

Khi cần làm mới các mốc giờ của dữ liệu mẫu, chạy `php artisan migrate:fresh --seed` trên CSDL demo riêng có thể đặt lại. Lệnh xóa toàn bộ bảng của CSDL đã cấu hình.

## Đối chiếu màn hình với UC01–UC17

Số hiệu theo [bảng đối chiếu backend](../backend/README.md#đối-chiếu-chức-năng-uc01uc17). Mốc ở cột cuối là giai đoạn thực hiện.

| UC | Chức năng | Màn hình hoặc vị trí | Giai đoạn |
|---|---|---|---|
| UC01 | Đăng ký tài khoản | Đăng ký | 1 |
| UC02 | Đăng nhập | Đăng nhập, Khởi động để khôi phục phiên | 1 |
| UC03 | Đăng xuất | Hồ sơ | 1 |
| UC04 | Danh sách sự kiện | Khám phá | 2 |
| UC05 | Tìm kiếm và lọc | Khám phá | 2 |
| UC06 | Chi tiết sự kiện | Chi tiết sự kiện | 2 |
| UC07 | Đăng ký buổi | Chi tiết sự kiện | 3 |
| UC08 | Hủy đăng ký | Chi tiết sự kiện | 3 |
| UC09 | Xem sự kiện đã đăng ký | Đã đăng ký | 3 |
| UC10 | Tạo sự kiện | Nút `+` mở form tạo | 4 |
| UC11 | Xem sự kiện đã tạo | Quản lý sự kiện | 4 |
| UC12 | Cập nhật sự kiện | Chi tiết và form sửa | 5 |
| UC13 | Hủy sự kiện | Chi tiết sự kiện | 5 |
| UC14 | Xem người đăng ký | Danh sách người đăng ký theo buổi | 5 |
| UC15 | Xem hồ sơ | Hồ sơ | 1 |
| UC16 | Cập nhật hồ sơ | Sửa hồ sơ | 6 |
| UC17 | Xóa sự kiện đã hủy | Chi tiết sự kiện | 5 |

## Quyết định phát sinh

| Giai đoạn | Quyết định | Lý do |
|---|---|---|
| 1 | Giữ `material_ui` từ dự án Flutter ban đầu để dựng Material 3 trên SDK hiện có. | Dùng bộ widget và bộ bản địa hóa Material tương ứng trên Flutter 3.50.1. |
| 1 | Debug thay scheme, host và port của ảnh `localhost` hoặc `127.0.0.1` bằng `API_BASE_URL`, giữ nguyên đường dẫn và query. | URL ảnh backend trả về trên máy phát triển vẫn mở được từ emulator hoặc điện thoại. |
| 1 | Tắt Android Auto Backup cho app dùng `flutter_secure_storage`. | Khôi phục dữ liệu sao lưu có thể không giải mã được token trên thiết bị khác. [Tài liệu plugin](https://pub.dev/packages/flutter_secure_storage#disabling-auto-backup) |
| 1 | Nút `+` hiển thị ở giữa thanh điều hướng và ở trạng thái vô hiệu hóa. | Form tạo sự kiện thuộc Giai đoạn 4. |
| 2 | Đổi tiêu chí tìm, lọc hoặc làm mới luôn bắt đầu lại từ trang đầu. Xóa bộ lọc giữ từ khóa đang nhập. | Giữ kết quả đúng với tiêu chí hiện tại và tránh nối nhầm dữ liệu của truy vấn cũ. |
| 2 | Chọn ngày gợi ý từ thẻ Khám phá khi ngày còn trong lịch. Nếu không, chọn buổi đầu tiên chưa kết thúc theo thứ tự server trả về. | Màn chi tiết khớp với buổi người dùng vừa xem trên thẻ. |

## Sai lệch API

Chưa phát hiện sai lệch khi đối chiếu tài liệu backend cho luồng tài khoản, danh sách Khám phá và Chi tiết sự kiện.
