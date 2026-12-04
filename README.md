# EventHub — Flutter Android

Ứng dụng quản lý và đăng ký sự kiện qua REST API EventHub. App hỗ trợ tài khoản, chỉnh sửa hồ sơ, khám phá, đăng ký theo buổi, quản lý sự kiện và xem người đăng ký theo từng buổi. Application ID Android là `com.example.mobile`, tên hiển thị là **EventHub**.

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

APK debug ở `build/app/outputs/flutter-apk/app-debug.apk`. Truyền địa chỉ backend mà thiết bị có thể truy cập. APK debug dùng mặc định `10.0.2.2:8000` khi build không truyền địa chỉ.

## APK release với backend HTTPS

Sau khi triển khai backend HTTPS, nhập URL gốc thật và kiểm tra `/up` trước khi build. Giữ khóa ký và mật khẩu ngoài Git. Khi phát hành, cấu hình khóa ký riêng trong Gradle. [Hướng dẫn ký ứng dụng của Flutter](https://docs.flutter.dev/deployment/android#sign-the-app)

```powershell
$eventHubApiUrl = (Read-Host 'URL HTTPS đã triển khai').TrimEnd('/')
if ($eventHubApiUrl -notmatch '^https://') {
    throw 'Nhập URL HTTPS của backend đã triển khai.'
}
Invoke-RestMethod "$eventHubApiUrl/up" -ErrorAction Stop
flutter build apk --release "--dart-define=API_BASE_URL=$eventHubApiUrl"
```

APK release ở `build/app/outputs/flutter-apk/app-release.apk`. Khi demo bằng backend HTTP nội bộ, dùng APK debug theo phần trên.

| Hiện tượng | Kiểm tra |
|---|---|
| Điện thoại không gọi được API | Điện thoại và máy tính cần cùng mạng. Dùng đúng IP LAN, chạy backend trên `0.0.0.0` và kiểm tra tường lửa cổng 8000. Thử mở `/up` từ trình duyệt của điện thoại. |
| Emulator không kết nối `localhost` | Dùng `10.0.2.2` để truy cập máy chạy emulator. Kiểm tra port backend đúng theo `API_BASE_URL`. |
| Android từ chối HTTP | Manifest chính khai báo `INTERNET`. Bản debug cho phép HTTP local. Bản release dùng HTTPS. |
| Avatar trống | Kiểm tra URL công khai và `APP_URL` ở backend. App hiển thị biểu tượng thay thế khi ảnh thiếu hoặc tải lỗi. |

## Thử Khám phá và Chi tiết sự kiện

1. Đăng nhập và mở **Khám phá**. Danh sách mặc định lấy sự kiện chưa hủy còn ít nhất một buổi chưa kết thúc.
2. Tìm theo tên hoặc địa điểm. Thử **Hôm nay**, **Ngày mai** và **Cuối tuần**, rồi mở **Bộ lọc** để chọn trạng thái và khoảng ngày. Với dữ liệu demo mới, **Đã kết thúc** có sự kiện *Gặp gỡ Cộng đồng* và **Đã hủy** có hai sự kiện.
3. Kéo xuống để làm mới. Khi server còn trang kế tiếp, cuộn tới cuối để tải thêm kết quả với cùng bộ lọc.
4. Mở một thẻ và đổi ngày trong **Lịch trình**. Ngày, giờ, địa điểm, số chỗ và trạng thái ở cuối màn hình đổi theo ngày đã chọn.

`GET /events` gửi `q`, `status`, `start_date`, `end_date` và `page` khi có giá trị. Thẻ hiển thị `representative_schedule` từ API. Ngày của buổi đại diện có thể nằm ngoài khoảng ngày đang lọc. `GET /events/{id}` cung cấp toàn bộ lịch cho màn chi tiết.

Khi cần làm mới các mốc giờ của dữ liệu mẫu, chạy `php artisan migrate:fresh --seed` trên CSDL demo riêng có thể đặt lại. Lệnh xóa toàn bộ bảng của CSDL đã cấu hình.

## Thử đăng ký buổi

1. Đăng nhập bằng `user1@eventhub.test`, mở một sự kiện còn chỗ và chọn ngày trong **Lịch trình**. Bấm **Đăng ký**, rồi vào tab **Đã đăng ký** để xem ngày vừa chọn.
2. Từ Chi tiết, bấm **Hủy đăng ký** và kiểm tra ngày hiển thị trong hộp thoại. Sau khi xác nhận, tab **Đã đăng ký** bỏ ngày đó. Nếu sự kiện còn ngày khác đã đăng ký, thẻ sự kiện vẫn xuất hiện.
3. Mở lại ngày vừa hủy. Nếu server cho đăng ký và buổi còn chỗ, bấm **Đăng ký lại**.
4. Trong dữ liệu demo mới, mở *Thực hành Thiết kế API* bằng `user1@eventhub.test`. Buổi đã đủ chỗ hiển thị **Đã đầy**. Để tái hiện lỗi tranh chỗ cuối trên app, làm theo [mục 10 của đặc tả](prompt-mobile.md#10-kịch-bản-demo-nghiệm-thu-cuối).

| API | Yêu cầu |
|---|---|
| `POST /schedules/{id}/registration` | Body rỗng. Server trả `201` khi đăng ký mới, `200` khi đăng ký lại hoặc yêu cầu đã được xử lý. |
| `PATCH /schedules/{id}/registration` | JSON đúng `{"status":"da_huy_dang_ky"}`. |
| `GET /me/registrations?page=1` | Phân trang theo sự kiện. Mỗi thẻ chỉ hiện các buổi còn đăng ký, kể cả buổi đã kết thúc hoặc sự kiện đã hủy. |

## Thử tạo và xem sự kiện đã tạo

1. Đăng nhập, bấm **+**, chọn một ảnh bìa JPG, PNG hoặc WebP. Xem trước ảnh rồi thử đổi hoặc xóa ảnh nếu cần.
2. Điền tiêu đề, mô tả và hai buổi vào hai ngày khác nhau. Thử chọn ngày trước hôm nay và thử nhập một giờ đã qua trong hôm nay theo giờ Việt Nam. Mỗi buổi cần có sức chứa từ 1 đến 1.000.
3. Bấm **Tạo sự kiện**. Kiểm tra thẻ mới có ảnh và đủ hai buổi trong **Quản lý sự kiện**. Mở **Khám phá** với bộ lọc **Sắp diễn ra** và ô tìm kiếm rỗng để thấy sự kiện mới.
4. Nếu app báo **Chưa xác nhận được kết quả**, bấm **Kiểm tra sự kiện** để mở danh sách đã tạo. Đóng danh sách để quay về form với nội dung đã nhập. Chỉ gửi lại sau khi đã kiểm tra.

| API | Yêu cầu |
|---|---|
| `GET /me/events?page=1` | Lấy danh sách sự kiện của tài khoản đang đăng nhập, gồm toàn bộ lịch của mỗi sự kiện. |
| `POST /events` | Gửi JSON với `schedules` là mảng khi tạo không có ảnh. Khi có ảnh, gửi multipart với tệp `image` và một trường văn bản `schedules` chứa mảng JSON. |

Ví dụ, nếu API trả `errors["schedules.0.capacity"]`, app hiển thị thông báo đầu tiên của trường đó ngay dưới ô **Sức chứa** của buổi đầu tiên trong form.

## Chọn địa điểm và mở chỉ đường

1. Đặt khóa Google Places ở Laravel theo [hướng dẫn backend](../backend/README.md#google-maps-cho-địa-điểm-từng-buổi) và cập nhật CSDL bằng migration mới.
2. Trong từng buổi của form tạo hoặc sửa, bấm **Tìm địa điểm**, gõ từ khóa và chọn kết quả. Điền **Địa điểm** với địa chỉ hoặc chỉ dẫn người tham dự cần đọc, chẳng hạn tên cơ sở, phòng và cổng vào. Có thể bỏ liên kết Google của buổi ngay trong form.
3. Sau khi lưu, chọn ngày trong Chi tiết sự kiện. Buổi có liên kết Google hiển thị **Chỉ đường** để mở Google Maps hoặc trình duyệt. Buổi chỉ đọc vẫn giữ địa điểm và mã đã lưu.
4. Nếu chưa bật Google Places hoặc tìm kiếm gặp lỗi, nhập địa điểm và lưu theo cách thông thường.

## Thử sửa, hủy, xóa và xem người đăng ký

1. Đăng nhập bằng `owner@eventhub.test`, mở **Chuỗi Chia sẻ Hai ngày** trong **Quản lý sự kiện** và bấm **Sửa sự kiện**. Buổi đã qua hiển thị **Chỉ đọc**. Thử sửa mô tả, ảnh bìa hoặc địa điểm của buổi còn sửa được.
2. Để thử form cũ, giữ form sửa đang mở. Dùng Thunder Client gửi một bản cập nhật khác với `version` hiện tại của sự kiện. Quay lại app, sửa một trường và bấm **Lưu thay đổi**. Chọn **Tải lại dữ liệu mới** trong hộp thoại để bỏ bản nháp và lấy phiên bản mới từ máy chủ.
3. Trong Chi tiết, đổi ngày rồi bấm **Người đăng ký**. Đối chiếu tên sự kiện, ngày, tổng số người và số thứ tự trong bảng. Thử mở danh sách khi sự kiện đã hủy.
4. Bấm **Hủy sự kiện** ở sự kiện có cờ `can_cancel_event` và đọc nội dung xác nhận. Sau khi hủy, người đã đăng ký vẫn tự hủy đăng ký được trong app của họ.
5. Mở **Seminar Đã hủy còn đăng ký**. Nút **Xóa sự kiện** chỉ xuất hiện sau khi `user1@eventhub.test` hủy đăng ký buổi và chủ bấm **Tải lại chi tiết**. Với dữ liệu demo mới, chủ có thể xóa ngay **Buổi giao lưu Đã hủy** và app sẽ trở về **Quản lý sự kiện**.

| API | Yêu cầu |
|---|---|
| `PATCH /events/{id}` | Khi sửa, gửi `version` và các trường thay đổi. Khi thay ảnh, dùng `POST` multipart kèm `_method=PATCH`, `version` và tệp `image`. Khi xóa ảnh qua JSON, gửi `remove_image: true`. Nếu thay đổi lịch, gửi đủ lịch cuối cùng và giữ `id` của các buổi cũ. |
| `PATCH /events/{id}` | Khi hủy sự kiện, gửi JSON `{"status":"da_huy"}`. |
| `DELETE /events/{id}` | Body rỗng. Chủ có thể xóa sự kiện đã hủy sau khi tất cả đăng ký đã được hủy. |
| `GET /schedules/{id}/registrations?page=1` | Danh sách người còn đăng ký của buổi, chỉ dành cho chủ sự kiện. `meta.total` là tổng số người còn đăng ký của buổi. |

## Thử sửa hồ sơ và avatar

1. Chạm ảnh góc phải trên thanh **EventHub** hoặc mở tab **Hồ sơ**. Bấm **Sửa hồ sơ**, cập nhật họ tên và địa chỉ rồi bấm **Lưu thay đổi**.
2. Chọn **Đổi ảnh** và chọn JPG, PNG hoặc WebP từ thư viện. Kiểm tra ảnh xem trước trên form, rồi lưu để thấy ảnh mới trên thanh EventHub.
3. Chọn **Xóa ảnh** và xóa nội dung ô **Địa chỉ**, rồi lưu. Kiểm tra biểu tượng thay thế và dòng **Chưa có địa chỉ** trong tab Hồ sơ.
4. Bật chế độ tối trong cài đặt Android. Thử lại các màn trên và [kịch bản nghiệm thu trong đặc tả](prompt-mobile.md#10-kịch-bản-demo-nghiệm-thu-cuối).

| API | Yêu cầu |
|---|---|
| `GET /me` | Lấy hồ sơ khi khôi phục phiên. Sau khi sửa thành công, app nhận hồ sơ mới từ phản hồi API và cập nhật cả thanh EventHub. |
| `PATCH /me` | JSON gồm các trường thay đổi. `address: null` xóa địa chỉ, `remove_avatar: true` xóa ảnh. |
| `POST /me` | Khi thay ảnh, gửi multipart có `_method=PATCH`, tệp `avatar` và các trường văn bản đã đổi. Ảnh tối đa 5.120 KiB. |

## Thử thông báo trong app

1. Chạy migration mới trên backend. Dùng một tài khoản tham gia đăng ký buổi, rồi mở **chuông cạnh ảnh đại diện** ở tài khoản chủ để xem thông báo đăng ký.
2. Chủ sửa giờ hoặc địa điểm của buổi vừa có người đăng ký. Người tham gia mở chuông và bấm thông báo để xem buổi được sửa.
3. Chủ hủy sự kiện. Mỗi người còn đăng ký nhận một thông báo hủy có thể đọc trong danh sách. Dùng **Đánh dấu tất cả đã đọc** để cập nhật số trên chuông.
4. Sau khi toàn bộ người tham gia hủy đăng ký và chủ xóa sự kiện, kiểm tra lịch sử thông báo vẫn đọc được. Các thông báo có buổi đã bị xóa hiển thị dưới dạng nội dung.

Số chưa đọc lấy khi mở app, quay lại app hoặc mở chuông. Kéo xuống ở danh sách thông báo để làm mới.

## Đối chiếu màn hình với UC01–UC18

Số hiệu theo [bảng đối chiếu backend](../backend/README.md#đối-chiếu-chức-năng-uc01uc18). Mốc ở cột cuối là giai đoạn thực hiện.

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
| UC18 | Xem và đánh dấu thông báo | Chuông trên thanh EventHub, màn Thông báo | Bổ sung |

## Quyết định phát sinh

| Giai đoạn | Quyết định | Lý do |
|---|---|---|
| 1 | Giữ `material_ui` từ dự án Flutter ban đầu để dựng Material 3 trên SDK hiện có. | Dùng bộ widget và bộ bản địa hóa Material tương ứng trên Flutter 3.50.1. |
| 1 | Debug thay scheme, host và port của ảnh `localhost` hoặc `127.0.0.1` bằng `API_BASE_URL`, giữ nguyên đường dẫn và query. | URL ảnh backend trả về trên máy phát triển vẫn mở được từ emulator hoặc điện thoại. |
| 1 | Tắt Android Auto Backup cho app dùng `flutter_secure_storage`. | Khôi phục dữ liệu sao lưu có thể không giải mã được token trên thiết bị khác. [Tài liệu plugin](https://pub.dev/packages/flutter_secure_storage#disabling-auto-backup) |
| 1 | Nút `+` hiển thị ở giữa thanh điều hướng và ở trạng thái vô hiệu hóa. | Form tạo sự kiện thuộc Giai đoạn 4. |
| 2 | Đổi tiêu chí tìm, lọc hoặc làm mới luôn bắt đầu lại từ trang đầu. Xóa bộ lọc giữ từ khóa đang nhập. | Giữ kết quả đúng với tiêu chí hiện tại và tránh nối nhầm dữ liệu của truy vấn cũ. |
| 2 | Chọn ngày gợi ý từ thẻ Khám phá khi ngày còn trong lịch. Nếu không, chọn buổi đầu tiên chưa kết thúc theo thứ tự server trả về. | Màn chi tiết khớp với buổi người dùng vừa xem trên thẻ. |
| 3 | Khóa thao tác đăng ký của sự kiện đang gửi cho đến khi tải lại chi tiết. Làm mới Khám phá với bộ lọc hiện tại và làm mới Đã đăng ký. | Số chỗ và nút thao tác phản ánh dữ liệu mới từ server, kể cả khi người dùng khác vừa lấy chỗ cuối. |
| 3 | Mở Chi tiết từ Đã đăng ký sẽ chọn sẵn buổi đầu tiên API trả về trong thẻ. | Đưa người dùng đến một buổi mình đã đăng ký. |
| 4 | Sau khi tạo, mở Quản lý sự kiện và tải lại trang đầu của danh sách. Khám phá giữ bộ lọc và từ khóa hiện tại khi tải lại. | Người dùng thấy sự kiện mới và tiếp tục được truy vấn đang dùng. |
| 4 | Dùng trình chọn ảnh hệ thống, yêu cầu giảm chiều rộng tối đa xuống 1.920 px và chất lượng xuống 85 nếu trình chọn hỗ trợ. Kiểm tra định dạng và giới hạn 5.120 KiB trên tệp sẽ gửi. | Ảnh có thể nhẹ hơn khi tải lên. App dùng định dạng nhận diện từ nội dung tệp. [Tài liệu image_picker](https://pub.dev/packages/image_picker) |
| 4 | Tắt đích Windows Desktop trong cấu hình Flutter của dự án Android. | `flutter pub get` chạy trên Windows mà không cần quyền tạo liên kết thư mục cho plugin desktop. |
| 5 | Dùng nút **Tải lại chi tiết** cho chủ sự kiện. Sau thao tác ghi, tải lại các danh sách đang mở và giữ bộ lọc Khám phá. | Chủ có thể cập nhật quyền xóa sau khi người tham gia hủy đăng ký bằng tài khoản khác. |
| 5 | Nếu máy chủ từ chối bỏ một buổi vì vừa có người đăng ký và xác định được buổi đó, app tải lịch mới và đưa buổi trở lại form. | Chủ giữ được các chỉnh sửa khác trong cùng bản nháp. |
| 5 | Bảng người đăng ký dùng nút **Tải thêm**. | Giữ số thứ tự nối tiếp và để người dùng chủ động mở trang kế tiếp. |
| 6 | Chỉ cập nhật hồ sơ và ảnh trên thanh EventHub sau khi API trả hồ sơ đã lưu. | Ảnh xem trước và dữ liệu đã lưu có thể khác nhau khi yêu cầu thất bại. |
| 6 | Gửi `address` là chuỗi rỗng trong multipart khi đổi ảnh và xóa địa chỉ cùng lúc. | Middleware Laravel chuyển chuỗi rỗng thành `null`, nên app lưu được cả hai thay đổi trong một yêu cầu. |
| 6 | Chế độ ngoài debug yêu cầu `API_BASE_URL` dùng HTTPS. | Bản demo HTTP qua LAN dùng cấu hình debug của Android. |
| Google Maps | Tìm gợi ý qua Laravel, chờ 400 ms sau khi gõ và mở chỉ đường bằng liên kết Maps trên Android. | Giữ khóa Google trên máy chủ và giảm số lượt truy vấn trong lúc gõ. |

## Sai lệch API

Hợp đồng API của các luồng đã triển khai khớp tài liệu backend. Các lỗi `409` về sức chứa hoặc xóa buổi có thông báo chung khi API chưa cung cấp vị trí và ứng dụng chưa xác định được đúng buổi.
