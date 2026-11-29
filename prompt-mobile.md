# Đặc tả ứng dụng di động EventHub (Flutter, Android)

Ứng dụng cho niên luận "Ứng dụng quản lý và đăng ký sự kiện dành cho sinh viên Đại học Cần Thơ". Backend Laravel đã hoàn thành. Ứng dụng này chỉ là client của REST API đó. Quy tắc làm việc: `AGENTS.md`.

## 1. Phạm vi
Làm UC01–UC17 trên Android:
- Tài khoản: đăng ký, đăng nhập, đăng xuất, xem và sửa hồ sơ (kèm ảnh đại diện).
- Người tham gia: khám phá, tìm và lọc sự kiện, xem chi tiết, đăng ký từng buổi, hủy đăng ký, xem sự kiện đã đăng ký.
- Chủ sự kiện: tạo, sửa (kèm lịch nhiều buổi và ảnh bìa), hủy sự kiện, xóa sự kiện đã hủy, xem danh sách người đăng ký từng buổi, xem sự kiện của tôi.

Ngoài phạm vi: chế độ ngoại tuyến, thông báo đẩy, QR, thêm vào lịch, iOS, máy tính bảng, quên mật khẩu, đa ngôn ngữ (chỉ tiếng Việt).

## 2. Công nghệ
- Flutter stable đang cài trên máy, Dart null-safety. Chỉ Android.
- `flutter_riverpod` (không dùng sinh mã), `go_router`, `dio`, `flutter_secure_storage`, `image_picker`, `intl` (locale `vi`), `cached_network_image`. Thư viện test: `flutter_test`, `mocktail`.
- Model viết tay (`fromJson`), không dùng freezed/json_serializable.
- Material 3, hỗ trợ sáng và tối. AI tự chọn màu chủ đạo và bố cục, nhất quán toàn app (một `ColorScheme.fromSeed`, một bộ khoảng cách, thẻ bo góc).
- Tên ứng dụng "EventHub". Application id đề xuất `vn.edu.ctu.eventhub` (xác nhận với người dùng ở GĐ1).

Cấu trúc:
```
lib/
  main.dart, app.dart
  core/ (config, network/api_client, errors, router, theme, widgets, utils/date_format, l10n/strings)
  features/
    auth/ (data, domain, presentation)
    events/
    registrations/
    profile/
```

## 3. Cấu hình môi trường
- Địa chỉ gốc: `String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000')`. App tự nối `/api/v1`. Người dùng không nhập `/api/v1`.
- Emulator dùng `10.0.2.2:8000`. Điện thoại thật dùng IP LAN của máy chạy backend, ví dụ `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000`. Backend cần chạy `php artisan serve --host=0.0.0.0` và điện thoại cùng mạng Wi‑Fi.
- Android: khai báo quyền `INTERNET` trong `AndroidManifest.xml` chính (bản release thiếu quyền này sẽ không gọi được mạng). Cho phép HTTP không mã hóa (`usesCleartextTraffic`) để chạy demo local; ghi chú trong README rằng khi deploy phải dùng HTTPS và tắt cờ này.
- Ảnh: `image_url` backend trả là URL tuyệt đối. Nếu host trong URL là `localhost`/`127.0.0.1` (do cấu hình `APP_URL`), thay host bằng host của `API_BASE_URL` trước khi tải; ghi việc này vào mục "Quyết định phát sinh".
- Cấp quyền đọc ảnh: dùng trình chọn ảnh hệ thống của `image_picker`, không xin quyền kho lưu trữ rộng.

## 4. Lớp gọi API
- Một `Dio` duy nhất: `baseUrl = <API_BASE_URL>/api/v1`, header `Accept: application/json`, timeout kết nối/nhận 15 giây (tải ảnh lên 60 giây).
- Interceptor gắn `Authorization: Bearer <token>` nếu có token.
- Thành công: `{"data": ...}`. Danh sách: `{data, meta:{current_page,per_page,last_page,total}, links:{next,...}}`; trang tiếp theo gọi `page+1` khi `links.next != null`. 20 mục mỗi trang.
- Lỗi: `{code, message, errors?}`. Chuyển thành `ApiException(httpStatus, code, message, fieldErrors)`. Mất mạng/timeout thành `NetworkException` với thông báo "Không kết nối được máy chủ. Kiểm tra mạng và thử lại."
- Bảng xử lý:

| Tình huống | Hành vi |
|---|---|
| 401 `UNAUTHENTICATED` (ngoại trừ khi đang đăng nhập) | Xóa token, về màn Đăng nhập, báo "Phiên đăng nhập đã hết hạn" |
| 403 `FORBIDDEN` | Snackbar dùng `message` của máy chủ |
| 404 `NOT_FOUND` | Màn "Không tìm thấy", nút quay lại; nếu đang ở danh sách thì làm mới |
| 422 `INVALID_CREDENTIALS` | Hiện dưới form đăng nhập, không phân biệt email hay mật khẩu sai |
| 422 `VALIDATION_FAILED` | Gắn `errors[field][0]` vào đúng ô nhập. Khóa lịch dạng `schedules.0.capacity` gắn vào ô tương ứng của thẻ buổi thứ 0 |
| 429 `TOO_MANY_REQUESTS` | Đọc header `Retry-After`, hiện "Thử lại sau N giây", khóa nút tương ứng trong thời gian đó |
| 413 `PAYLOAD_TOO_LARGE` | "Tệp quá lớn" (ảnh tối đa 5 MB) |
| 500 `INTERNAL_ERROR` và lỗi khác | Thông báo chung, nút "Thử lại" |
| 409 | Xem bảng mã 409 bên dưới |

Mã 409 (hiện `message` của máy chủ, kèm hành động):

| Mã | Hành động của app |
|---|---|
| `SCHEDULE_FULL` | Tải lại chi tiết sự kiện để cập nhật số chỗ |
| `SCHEDULE_NOT_EDITABLE`, `SCHEDULE_ALREADY_STARTED` | Tải lại chi tiết, ẩn nút tương ứng |
| `EVENT_VERSION_CONFLICT` | Hộp thoại "Sự kiện vừa được thay đổi", nút "Tải lại dữ liệu mới" (nạp lại form từ server, nêu rõ phần đang nhập sẽ mất) |
| `EVENT_CANCELLED`, `EVENT_LOCKED` | Tải lại chi tiết, đóng form sửa |
| `SCHEDULE_HAS_ACTIVE_REGISTRATIONS`, `CAPACITY_BELOW_ACTIVE_REGISTRATIONS` | Gắn lỗi vào buổi liên quan nếu xác định được, nếu không hiện snackbar |
| `EVENT_NOT_CANCELLED`, `EVENT_HAS_ACTIVE_REGISTRATIONS` | Tải lại chi tiết, cập nhật nút Xóa |

- Cờ `can_register`, `can_cancel_registration`, `can_edit`, `can_cancel_event`, `can_delete` do server tính. App **chỉ dùng chúng để bật/ẩn nút**, không tự suy ra quyền từ ngày giờ. Server vẫn là nơi quyết định cuối.
- Ngày giờ: `DD-MM-YYYY`, `HH:mm:ss`, timestamp `DD-MM-YYYY HH:mm:ss` đều theo giờ Việt Nam. Viết một hàm phân tích chặt (từ chối chuỗi sai định dạng, không để `DateTime.parse` tự sửa) và một hàm định dạng để gửi lên. Hiển thị cho người dùng: `dd/MM/yyyy`, `HH:mm`. Không đổi múi giờ theo thiết bị; xem mọi mốc là giờ Việt Nam.

## 5. Mô hình dữ liệu (theo API)
- `User`: `id, full_name, email, role, avatar_url?, address?`.
- Đăng nhập: `POST /login` → `data:{token, token_type, expires_at, user}`. Đăng ký: `POST /register` → `201 data: User` (không có token; sau đăng ký thành công chuyển về Đăng nhập với email đã điền sẵn).
- `EventCard`: `id, title, image_url?, status, created_at, cancelled_at?, representative_schedule{id,date,start_time,end_time,location}`.
- `EventDetail`: `EventCard` + `description, creator{id,full_name,email,avatar_url}, version, updated_at, schedules[]`, cờ `can_edit, can_cancel_event, can_delete`.
- `Schedule`: `id, date, start_time, end_time, location, capacity, registered_count, remaining_slots, status, my_registration?, can_register, can_cancel_registration`.
- `Registration`: `id, schedule_id, status (da_dang_ky|da_huy_dang_ky), registered_at, cancelled_at?`.
- `Participant`: `id, user{id,full_name,email}, registered_at`.
- Nhãn trạng thái (không hiển thị mã thô):

| Mã | Nhãn |
|---|---|
| `mo_dang_ky` | Mở đăng ký |
| `dong_dang_ky` | Đã đầy / Đóng đăng ký |
| `dang_dien_ra` | Đang diễn ra |
| `da_ket_thuc` | Đã kết thúc |
| `da_huy` (sự kiện) | Đã hủy |
| `da_dang_ky` | Đã đăng ký |
| `da_huy_dang_ky` | Đã hủy đăng ký |

Model phải chịu được trường lạ và trường `null` hợp lệ. Giá trị `status` không biết thì hiện nguyên văn và không làm app lỗi.

## 6. Màn hình và luồng
Điều hướng: `go_router` có redirect theo trạng thái đăng nhập. Thanh dưới 4 tab: **Khám phá**, **Đã đăng ký**, **Sự kiện của tôi**, **Hồ sơ**.

1. **Khởi động (splash):** đọc token; nếu có thì gọi `GET /me` để xác thực. 401 → Đăng nhập. Lỗi mạng → màn thử lại, không xóa token.
2. **Đăng nhập (UC02) / Đăng ký (UC01):** kiểm tra định dạng phía app (email hợp lệ, mật khẩu không rỗng), lỗi chi tiết lấy từ server. Ẩn/hiện mật khẩu. Đăng ký thành công → Đăng nhập với email điền sẵn. Hiển thị yêu cầu mật khẩu đúng theo `RegisterRequest` của backend (đọc file này, không đoán).
3. **Khám phá (UC05, UC06):** danh sách thẻ sự kiện (ảnh bìa hoặc ảnh thay thế, tiêu đề, nhãn trạng thái, ngày giờ và địa điểm buổi đại diện). Ô tìm kiếm (debounce 400 ms, `q`), nút lọc mở bottom sheet gồm trạng thái, từ ngày, đến ngày (gửi `DD-MM-YYYY`, kiểm tra từ ≤ đến). Kéo để làm mới, cuộn đến cuối thì tải trang tiếp, có chỉ báo tải.
4. **Chi tiết sự kiện (UC07):** ảnh, tiêu đề, trạng thái, mô tả, người tạo (tên, email), danh sách buổi. Mỗi buổi: ngày, giờ, địa điểm, đã đăng ký/sức chứa, nhãn trạng thái, và nút theo cờ: **Đăng ký** (`can_register`) hoặc **Hủy đăng ký** (`can_cancel_registration`, có hộp thoại xác nhận). Buổi đã đăng ký hiện nhãn "Đã đăng ký". Sự kiện đã hủy có biểu ngữ rõ ràng nhưng vẫn cho hủy đăng ký nếu cờ cho phép. Chủ sự kiện thấy menu: Sửa (`can_edit`), Hủy sự kiện (`can_cancel_event`), Xóa (`can_delete`), và nút "Người đăng ký" ở từng buổi.
5. **Đăng ký / hủy đăng ký (UC08, UC09):** `POST /schedules/{id}/registration` (đăng ký, body rỗng JSON `{}`) và `PATCH /schedules/{id}/registration` với body đúng `{"status":"da_huy_dang_ky"}`. Sau khi xong, tải lại chi tiết và làm mới danh sách "Đã đăng ký". Không cập nhật lạc quan; chờ server rồi hiển thị kết quả.
6. **Đã đăng ký (UC10):** `GET /me/registrations`, mỗi sự kiện một thẻ, chỉ hiện các buổi đang đăng ký của tôi. Trạng thái rỗng có nút "Khám phá sự kiện".
7. **Sự kiện của tôi (UC11):** `GET /me/events`; nút nổi "Tạo sự kiện".
8. **Tạo / sửa sự kiện (UC12, UC13):** một form dùng chung.
   - Trường: tiêu đề (3–120), mô tả (≤3000), ảnh bìa (chọn từ thư viện, xem trước, thay, xóa; JPG/PNG/WebP ≤5 MB, kiểm tra trước khi gửi), danh sách thẻ buổi (1–30): ngày, giờ bắt đầu, giờ kết thúc, địa điểm (≤200), sức chứa (1–1000). Thêm/xóa thẻ buổi. Mỗi ngày chỉ một buổi.
   - Kiểm tra phía app chỉ để gợi ý nhanh (bắt buộc, độ dài, kết thúc sau bắt đầu, ngày không trùng, bắt đầu ở tương lai). Quyết định cuối là của server; mọi lỗi server phải hiển thị đúng ô.
   - Sửa: nạp từ `GET /events/{id}`, gửi kèm `version`. Chỉ gửi trường thay đổi. Nếu có đổi lịch thì gửi **toàn bộ** `schedules`: buổi cũ giữ `id`, buổi mới bỏ `id`, buổi đã qua/đang diễn ra gửi nguyên dữ liệu và hiển thị **chỉ đọc**, bỏ một buổi khỏi danh sách tức là yêu cầu xóa buổi (xác nhận trước; buổi còn đăng ký sẽ bị server từ chối).
   - Cách gửi: nếu không đổi ảnh dùng JSON (`POST /events` hoặc `PATCH /events/{id}`). Nếu chọn ảnh mới thì multipart: tạo bằng `POST /events`, sửa bằng `POST /events/{id}` kèm `_method=PATCH`; trường file là `image`, `schedules` là một trường văn bản chứa mảng JSON. Xóa ảnh: `remove_image:true` (JSON) hoặc `remove_image=1` (multipart). Chọn một thao tác ảnh mỗi lần gửi.
   - Thoát form khi đang có thay đổi chưa lưu thì hỏi xác nhận.
9. **Hủy sự kiện (UC14):** hộp thoại xác nhận nêu rõ hệ quả, gửi `PATCH /events/{id}` với JSON đúng `{"status":"da_huy"}`.
10. **Xóa sự kiện:** chỉ khi `can_delete`; `DELETE /events/{id}` body rỗng; xong về "Sự kiện của tôi" và làm mới.
11. **Người đăng ký (UC16):** `GET /schedules/{id}/registrations`, phân trang, hiện tên, email, thời điểm đăng ký, tổng số. Chỉ chủ sự kiện thấy nút vào màn này.
12. **Hồ sơ (UC03, UC04):** xem và sửa họ tên, địa chỉ, ảnh đại diện (`avatar`, `remove_avatar`, cùng quy tắc multipart như ảnh bìa). Đăng xuất (UC17): gọi `POST /logout`, dù gọi lỗi vẫn xóa token cục bộ.

Số hiệu UC trong file này là gần đúng. Đối chiếu với `PHAM-VI.md` của backend ở GĐ1; nếu lệch thì theo `PHAM-VI.md` và ghi vào "Quyết định phát sinh". Các màn trên phải phủ đủ UC01–UC17.

## 7. Quy tắc trải nghiệm
- Mọi màn dữ liệu có đủ 3 trạng thái: đang tải (skeleton hoặc vòng quay), rỗng (có hướng dẫn), lỗi (thông báo + "Thử lại").
- Hộp thoại xác nhận cho: đăng xuất, hủy đăng ký, hủy sự kiện, xóa sự kiện, xóa buổi, thoát form chưa lưu.
- Khóa nút khi đang gửi. Bàn phím không che ô nhập (cuộn được).
- Sau thao tác ghi, làm mất hiệu lực (invalidate) các provider liên quan: chi tiết, Khám phá, Đã đăng ký, Sự kiện của tôi.
- Ảnh thay thế khi không có hoặc tải lỗi. Văn bản dài cắt dòng hợp lý, không tràn.
- Tối thiểu: nhãn bán trợ năng cho nút biểu tượng, vùng chạm ≥48dp, tương phản đủ ở cả chế độ sáng và tối.

## 8. Kiểm thử
- Unit test: phân tích/định dạng ngày giờ (gồm ngày sai như 31-02), ánh xạ lỗi API → `ApiException` và thông báo, `fromJson` các model với dữ liệu mẫu lấy từ README backend, hàm dựng body tạo/sửa (đúng `schedules` giữ `id`, đúng `remove_image`).
- Widget test: form đăng nhập hiện lỗi từ server; thẻ buổi chỉ hiện nút theo cờ `can_*`; form sự kiện khóa buổi chỉ đọc.
- Dùng `mocktail` thay repository; không gọi mạng thật trong test.
- Thử thủ công theo mục 10 trên emulator và, nếu có, điện thoại thật.

## 9. Giai đoạn (dừng chờ OK sau mỗi giai đoạn)
- **GĐ1 Nền tảng + tài khoản:** khởi tạo dự án, theme, router, cấu hình môi trường, lớp API và xử lý lỗi, màn Splash/Đăng nhập/Đăng ký, lưu token, đăng xuất, test cho lớp lõi. Nghiệm thu: đăng nhập `user1@eventhub.test` được, mở lại app vẫn đăng nhập, token hết hạn/sai thì về Đăng nhập.
- **GĐ2 Khám phá + chi tiết:** danh sách, tìm, lọc, phân trang, chi tiết (chưa có nút ghi). Nghiệm thu: thấy 7 sự kiện mẫu đúng trạng thái; lọc `da_ket_thuc` ra "Gặp gỡ Cộng đồng".
- **GĐ3 Đăng ký:** đăng ký/hủy đăng ký từng buổi, tab "Đã đăng ký". Nghiệm thu: đăng ký buổi đầy nhận lỗi `SCHEDULE_FULL` và số chỗ được tải lại; đăng ký rồi hủy rồi đăng ký lại đều chạy.
- **GĐ4 Sự kiện của tôi + tạo:** danh sách, form tạo kèm lịch và ảnh, ánh xạ lỗi vào ô.
- **GĐ5 Sửa, hủy, xóa, người đăng ký:** form sửa với buổi chỉ đọc và `version`, hủy, xóa, danh sách người đăng ký. Nghiệm thu: sửa lệch `version` ra hộp thoại tải lại; xóa "Seminar Đã hủy còn đăng ký" bị chặn, xóa "Buổi giao lưu Đã hủy" thành công.
- **GĐ6 Hồ sơ + hoàn thiện:** sửa hồ sơ/ảnh, rà trạng thái tải/rỗng/lỗi, chế độ tối, README mobile, build APK (`flutter build apk --release --dart-define=API_BASE_URL=...`).

## 10. Kịch bản demo (nghiệm thu cuối)
Tài khoản: `owner@`, `user1@`, `user2@eventhub.test`, mật khẩu `password123`.
1. user1: đăng nhập → tìm "hội thảo" → đăng ký buổi → vào "Đã đăng ký" thấy → hủy → đăng ký lại.
2. user1: mở "Thực hành Thiết kế API" → đăng ký buổi đầy → thông báo hết chỗ.
3. owner: tạo sự kiện có 2 buổi và ảnh bìa → thấy trong "Sự kiện của tôi" và "Khám phá".
4. owner: sửa mô tả; mở hai máy cùng sửa để tái hiện `EVENT_VERSION_CONFLICT`.
5. owner: xem người đăng ký một buổi.
6. owner: hủy sự kiện → thử xóa "Seminar Đã hủy còn đăng ký" bị chặn → user1 hủy đăng ký → xóa được.
7. Mất mạng giữa chừng hiện thông báo kết nối, không văng app.
8. Đăng xuất rồi mở lại app về Đăng nhập.
Chạy `php artisan migrate:fresh --seed` trên CSDL demo ngay trước buổi trình bày để lấy lại đủ trạng thái.

## 11. Giao nộp
- Mã nguồn Flutter, `README.md` (cách chạy emulator và điện thoại thật, `--dart-define`, build APK, khắc phục lỗi thường gặp: `INTERNET`, cleartext, IP LAN, tường lửa cổng 8000), bảng "Quyết định phát sinh", mục "Sai lệch API" nếu có.
- Không đưa chuỗi bí mật hoặc APK ký thật vào git.
