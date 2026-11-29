# Đặc tả ứng dụng di động EventHub (Flutter, Android)

Ứng dụng di động cho đề tài niên luận "Ứng dụng quản lý và đăng ký sự kiện". Ứng dụng là công cụ chung, không gắn với một trường: không dùng chữ "sinh viên", mã số sinh viên, logo hay tên trường trong giao diện, văn bản và dữ liệu mẫu của app. Backend Laravel đã hoàn thành. Ứng dụng này chỉ là client của REST API đó. Quy tắc làm việc: `AGENTS.md`.

## 1. Phạm vi
Làm UC01–UC17 trên Android. Nguồn tài liệu: ưu tiên bản chép cục bộ trong `../backend/` nếu có; nếu không có thì dùng các liên kết dưới đây; nếu không mở được liên kết (ví dụ repo private) thì báo người dùng đính kèm file, không đoán nội dung. Dùng số hiệu UC theo [PHAM-VI.md của backend](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/PHAM-VI.md). Đối chiếu endpoint và cấu trúc JSON với [README backend](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/README.md) và [routes/api.php](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/routes/api.php). Quy tắc nghiệp vụ theo mục 3 của [prompt-backend.md](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/prompt-backend.md).

Phạm vi chức năng gồm các nhóm sau.
- Tài khoản: đăng ký, đăng nhập, đăng xuất, xem và sửa hồ sơ (kèm ảnh đại diện).
- Người tham gia: khám phá, tìm và lọc sự kiện, xem chi tiết, đăng ký từng buổi, hủy đăng ký, xem sự kiện đã đăng ký.
- Chủ sự kiện: tạo, sửa (kèm lịch nhiều buổi và ảnh bìa), hủy sự kiện, xóa sự kiện đã hủy, xem danh sách người đăng ký từng buổi, xem sự kiện của tôi.

Ngoài phạm vi: chế độ ngoại tuyến, thông báo đẩy, QR, thêm vào lịch, iOS, máy tính bảng, quên mật khẩu, đa ngôn ngữ (chỉ tiếng Việt).

## 2. Công nghệ
- Flutter stable đang cài trên máy, Dart null-safety. Chỉ Android.
- `flutter_riverpod` (không dùng sinh mã), `go_router`, `dio`, `flutter_secure_storage`, `image_picker`, `flutter_localizations` (SDK), `intl` (gọi `initializeDateFormatting('vi')` để định dạng ngày giờ). Trong `MaterialApp.router`, đặt `locale: Locale('vi')`, `supportedLocales: [Locale('vi')]` và `localizationsDelegates: GlobalMaterialLocalizations.delegates` để bộ chọn ngày giờ hiển thị tiếng Việt, `cached_network_image`. Thư viện test: `flutter_test`, `mocktail`.
- Model viết tay (`fromJson`), không dùng freezed/json_serializable.
- Material 3, hỗ trợ sáng và tối. AI tự chọn màu chủ đạo và bố cục, nhất quán toàn app (một `ColorScheme.fromSeed`, một bộ khoảng cách, thẻ bo góc).
- Tên hiển thị "EventHub". Giữ nguyên application id hiện có của dự án là `com.example.mobile`, không đổi tên package.

Cấu trúc thư mục (feature-first, hai tầng `data` và `presentation`, không có tầng `domain` vì đề tài nhỏ):
```
lib/
├── main.dart                         # ProviderScope + runApp
├── app.dart                          # MaterialApp.router, theme sáng/tối
├── core/
│   ├── config/app_config.dart        # API_BASE_URL (chỉ --dart-define, không dùng .env), nối /api/v1
│   ├── constants/
│   │   ├── api_endpoints.dart
│   │   ├── app_enums.dart            # EventStatus, ScheduleStatus, RegistrationStatus + nhãn tiếng Việt; giá trị lạ -> unknown, không lỗi
│   │   └── app_strings.dart          # chuỗi giao diện dùng chung và thông báo lỗi
│   ├── network/
│   │   ├── dio_client.dart
│   │   ├── auth_interceptor.dart     # gắn Bearer; gặp 401 thì gọi callback onUnauthorized (không import provider, tránh vòng phụ thuộc); bỏ qua 401 của /login
│   │   └── api_exception.dart        # ApiException, NetworkException, ánh xạ code -> thông báo, fieldErrors
│   ├── pagination/
│   │   ├── page_result.dart          # data + meta + links
│   │   └── paginated_notifier.dart   # lớp dùng chung: tải trang đầu, tải thêm, làm mới, trạng thái lỗi; Explore, Sự kiện của tôi, Đã đăng ký, Người đăng ký đều dùng
│   ├── router/
│   │   ├── app_router.dart           # go_router + redirect theo trạng thái đăng nhập
│   │   └── main_shell.dart           # thanh điều hướng dưới 4 tab (StatefulShellRoute)
│   ├── storage/token_storage.dart    # flutter_secure_storage
│   ├── theme/app_theme.dart
│   ├── utils/
│   │   ├── date_formatter.dart       # phân tích chặt và định dạng DD-MM-YYYY, HH:mm:ss; hiển thị dd/MM/yyyy, HH:mm
│   │   └── snackbar_helper.dart
│   └── widgets/                      # chỉ widget không gắn nghiệp vụ riêng
│       ├── status_badge.dart
│       ├── network_image_box.dart    # ảnh bìa và avatar, có ảnh thay thế khi null hoặc lỗi; sửa host localhost
│       ├── empty_state_view.dart     # rỗng / lỗi + nút Thử lại
│       ├── confirm_dialog.dart
│       └── loading_view.dart
└── features/
    ├── auth/                         # đăng ký, đăng nhập, đăng xuất, khôi phục phiên
    │   ├── data/models/{user_model, login_result}.dart
    │   ├── data/auth_repository.dart
    │   └── presentation/{providers/auth_provider.dart, screens/{splash,login,register}_screen.dart}
    ├── events/                       # khám phá, chi tiết, tạo, sửa, hủy, xóa, sự kiện của tôi
    │   ├── data/
    │   │   ├── models/{event_summary, my_event_summary, event_detail, schedule_model, creator_model}.dart
    │   │   ├── event_repository.dart             # gọi API
    │   │   └── event_request_builder.dart        # dựng body JSON hoặc multipart (tách riêng để unit test)
    │   └── presentation/
    │       ├── providers/{explore_provider, my_events_provider, event_detail_provider, event_form_provider}.dart
    │       ├── screens/{explore, event_detail, event_form, my_events}_screen.dart
    │       └── widgets/{event_card, schedule_item_card, schedule_form_tile, event_filter_sheet, image_picker_field, owner_actions_menu}.dart
    ├── registrations/                # đăng ký/hủy đăng ký, đã đăng ký, người đăng ký
    │   ├── data/models/{registration_model, registered_event, participant_model}.dart
    │   ├── data/registration_repository.dart
    │   └── presentation/
    │       ├── providers/{my_registrations_provider, registration_actions_provider, participants_provider}.dart
    │       └── screens/{my_registrations, schedule_participants}_screen.dart
    └── profile/
        ├── data/profile_repository.dart
        └── presentation/screens/{profile, edit_profile}_screen.dart
test/                                 # phản chiếu lib/: core/, features/...
```
Ghi chú cấu trúc:
- `event_card` nằm trong `features/events` vì gắn với dữ liệu sự kiện; `core/widgets` chỉ chứa thành phần không biết gì về nghiệp vụ.
- Ba danh sách dùng chung widget `EventCard`. Mỗi màn truyền dữ liệu cho thẻ từ model của endpoint tương ứng theo mục 5. Màn chi tiết dùng `EventDetail`.
- Màn Hồ sơ cập nhật lại người dùng hiện tại trong `auth_provider` sau khi sửa thành công.
- Đây là cấu trúc đề xuất. AI được thêm hoặc gộp file nhỏ khi cần, nhưng giữ đúng ranh giới tầng và ghi thay đổi lớn vào "Quyết định phát sinh".

## 3. Cấu hình môi trường
- Đọc địa chỉ gốc từ `API_BASE_URL` qua `--dart-define`. App tự nối `/api/v1`. Bản debug mặc định dùng `http://10.0.2.2:8000`. Bản release không có giá trị mặc định: nếu thiếu `API_BASE_URL`, `app_config` dừng sớm với thông báo rõ ràng, không để lỗi mạng khó hiểu.
- Emulator dùng `10.0.2.2:8000`. Điện thoại thật dùng IP LAN của máy chạy backend, ví dụ `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000`. Backend cần chạy `php artisan serve --host=0.0.0.0` và điện thoại cùng mạng Wi‑Fi.
- Khai báo quyền `INTERNET` trong manifest chính của Android. Chỉ bật `usesCleartextTraffic` trong manifest debug để chạy với backend local. Mặc định nghiệm thu và demo bằng `flutter run` hoặc APK debug kết nối backend local qua LAN. Chỉ build và nghiệm thu APK release khi người dùng đã triển khai backend HTTPS. Để tạo APK debug kết nối backend HTTP qua LAN, dùng (`flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:8000`) và ghi cách chạy trong README.
- `image_url` và `avatar_url` là URL tuyệt đối hoặc `null`. Cấu hình `APP_URL` của backend theo địa chỉ thiết bị truy cập được. Để hỗ trợ demo local, bản debug có thể dùng scheme, host và port từ `API_BASE_URL` khi URL ảnh trỏ tới `localhost` hoặc `127.0.0.1`, đồng thời giữ nguyên đường dẫn và query của ảnh. Ghi cách xử lý vào mục "Quyết định phát sinh".
- Cấp quyền đọc ảnh: dùng trình chọn ảnh hệ thống của `image_picker`, không xin quyền kho lưu trữ rộng.

## 4. Lớp gọi API
- Một `Dio` duy nhất: `baseUrl = <API_BASE_URL>/api/v1`, header `Accept: application/json`, timeout kết nối/nhận 15 giây (tải ảnh lên 60 giây).
- Interceptor gắn `Authorization: Bearer <token>` nếu có token.
- Thành công: `{"data": ...}`. Danh sách: `{data, meta:{current_page,per_page,last_page,total}, links:{next,...}}`; gọi trang `current_page + 1` với bộ lọc hiện tại khi `links.next != null`. Đọc kích thước trang từ `meta.per_page`.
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
| 413 `PAYLOAD_TOO_LARGE` | "Tệp quá lớn". Dựa vào HTTP status kể cả khi máy chủ trả body ngoài định dạng JSON |
| 500 `INTERNAL_ERROR` và lỗi khác | Thông báo chung. Cho thử lại với thao tác đọc. Nếu `POST /events` bị timeout, mất kết nối khi đang gửi hoặc trả lỗi 5xx, giữ dữ liệu form, báo **Chưa xác nhận được kết quả** và hướng dẫn kiểm tra **Sự kiện của tôi** trước khi gửi lại. Không tự gửi lại yêu cầu tạo sự kiện. |
| 409 | Xem bảng mã 409 bên dưới |

Mã 409 (hiện `message` của máy chủ, kèm hành động):

| Mã | Hành động của app |
|---|---|
| `SCHEDULE_FULL` | Tải lại chi tiết sự kiện để cập nhật số chỗ |
| `SCHEDULE_NOT_EDITABLE`, `SCHEDULE_ALREADY_STARTED` | Tải lại chi tiết và cập nhật nút theo cờ mới. Với buổi vừa bắt đầu, cập nhật trạng thái chỉ đọc trong form sửa |
| `EVENT_VERSION_CONFLICT` | Hộp thoại "Sự kiện vừa được thay đổi", nút "Tải lại dữ liệu mới" (nạp lại form từ server, nêu rõ phần đang nhập sẽ mất) |
| `EVENT_CANCELLED`, `EVENT_LOCKED` | Tải lại chi tiết và cập nhật các nút. Nếu lỗi xảy ra khi lưu form sửa, báo lý do trước khi đóng form |
| `SCHEDULE_HAS_ACTIVE_REGISTRATIONS`, `CAPACITY_BELOW_ACTIVE_REGISTRATIONS` | Gắn lỗi vào buổi liên quan nếu xác định được, nếu không hiện snackbar |
| `EVENT_NOT_CANCELLED`, `EVENT_HAS_ACTIVE_REGISTRATIONS` | Tải lại chi tiết, cập nhật nút Xóa |

- Cờ `can_register`, `can_cancel_registration`, `can_edit`, `can_cancel_event`, `can_delete` do server tính. App **chỉ dùng chúng để bật/ẩn nút**, không tự suy ra quyền từ ngày giờ. Server vẫn là nơi quyết định cuối.
- Ngày giờ: `DD-MM-YYYY`, `HH:mm:ss`, timestamp `DD-MM-YYYY HH:mm:ss` đều theo giờ Việt Nam. Viết một hàm phân tích chặt (từ chối chuỗi sai định dạng, không để `DateTime.parse` tự sửa) và một hàm định dạng để gửi lên. Hiển thị cho người dùng: `dd/MM/yyyy`, `HH:mm`. Không đổi múi giờ theo thiết bị; xem mọi mốc là giờ Việt Nam. Khi kiểm tra buổi bắt đầu ở tương lai, quy đổi về cùng một mốc rồi mới so sánh: dựng ngày giờ của buổi bằng `DateTime.utc(...)` rồi trừ 7 giờ (vì ngày giờ của buổi là UTC+7), và so với `DateTime.now().toUtc()`. Không so sánh trực tiếp với giờ máy. Bộ chọn giờ hiển thị `HH:mm`. Chỉ thêm `:00` cho giờ mới chọn hoặc giờ đã thay đổi. Giờ lấy từ API mà người dùng giữ nguyên thì gửi lại đủ `HH:mm:ss`, kể cả khi giây khác `00`.

## 5. Mô hình dữ liệu (theo API)
- `User`: `id, full_name, email, role, avatar_url?, address?`.
- Đăng nhập: `POST /login` → `data:{token, token_type, expires_at, user}`. Đăng ký: `POST /register` → `201 data: User` (không có token; sau đăng ký thành công chuyển về Đăng nhập với email đã điền sẵn).
- Dữ liệu chung của sự kiện gồm `id`, `title`, `image_url`, `status`, `created_at`, `cancelled_at`. `image_url` và `cancelled_at` có thể là `null`.

| Endpoint | Model | Trường bổ sung ngoài dữ liệu chung |
|---|---|---|
| `GET /events` | `EventSummary` | `representative_schedule` gồm `id`, `date`, `start_time`, `end_time`, `location`. Buổi đại diện có thể nằm ngoài khoảng ngày lọc. Dùng `status` cấp sự kiện cho nhãn trên thẻ. |
| `GET /me/events` | `MyEventSummary` | `schedules[]` và các cờ `can_edit`, `can_cancel_event`, `can_delete`. |
| `GET /me/registrations` | `RegisteredEvent` | `schedules[]` chỉ gồm các buổi người dùng còn đăng ký. Có thể gồm buổi đã kết thúc hoặc buổi thuộc sự kiện đã hủy. |
| `GET /events/{id}` | `EventDetail` | `description`, `creator{id,full_name,email,avatar_url}`, `version`, `updated_at`, `schedules[]`, `can_edit`, `can_cancel_event`, `can_delete`. |

- `Schedule` trong chi tiết và danh sách cá nhân gồm `id`, `date`, `start_time`, `end_time`, `location`, `capacity`, `registered_count`, `remaining_slots`, `status`, `my_registration`, `can_register`, `can_cancel_registration`. `my_registration` là `null` nếu người dùng chưa từng đăng ký buổi đó.
- `Registration` gồm `id`, `schedule_id`, `status`, `registered_at`, `cancelled_at`. `cancelled_at` là `null` khi đăng ký còn hiệu lực.
- `Participant` gồm `id`, `user{id,full_name,email}`, `registered_at`.

| Loại | Mã | Nhãn |
|---|---|---|
| Sự kiện, buổi | `mo_dang_ky` | Mở đăng ký |
| Sự kiện | `dong_dang_ky` | Đóng đăng ký |
| Buổi | `dong_dang_ky` | Đã đầy |
| Buổi | `dang_dien_ra` | Đang diễn ra |
| Sự kiện, buổi | `da_ket_thuc` | Đã kết thúc |
| Sự kiện | `da_huy` | Đã hủy |
| Đăng ký | `da_dang_ky` | Đã đăng ký |
| Đăng ký | `da_huy_dang_ky` | Đã hủy đăng ký |

Model bỏ qua trường dư và chấp nhận `null` ở các trường hợp lệ. Giá trị trạng thái chưa biết ánh xạ thành `unknown` và hiển thị **Không xác định**.

## 6. Màn hình và luồng
Điều hướng: `go_router` có redirect theo trạng thái đăng nhập. Thanh dưới 4 tab: **Khám phá**, **Đã đăng ký**, **Sự kiện của tôi**, **Hồ sơ**.

1. **Khởi động (splash):** đọc token; nếu có thì gọi `GET /me` để xác thực. 401 → Đăng nhập. Lỗi mạng → màn thử lại, không xóa token.
2. **Đăng nhập / Đăng ký:** kiểm tra định dạng phía app (email hợp lệ, mật khẩu không rỗng), lỗi chi tiết lấy từ server. Ẩn/hiện mật khẩu. Đăng ký thành công → Đăng nhập với email điền sẵn. Form đăng ký gửi `full_name` (2–100 ký tự sau khi cắt khoảng trắng), `email` (tối đa 254 ký tự), `password` (ít nhất 8 ký tự, tối đa 72 byte UTF-8) và `password_confirmation` khớp mật khẩu. Đối chiếu với [RegisterRequest.php](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/app/Http/Requests/V1/Auth/RegisterRequest.php).
3. **Khám phá:** danh sách thẻ sự kiện (ảnh bìa hoặc ảnh thay thế, tiêu đề, nhãn trạng thái, ngày giờ và địa điểm buổi đại diện). Ô tìm kiếm (debounce 400 ms, `q`), nút lọc mở bottom sheet gồm `status`, `start_date` và `end_date`. Các giá trị lọc trạng thái là `mo_dang_ky`, `dong_dang_ky`, `da_ket_thuc` và `da_huy`. Khi bỏ chọn, bỏ tham số `status` để lấy phạm vi mặc định gồm sự kiện chưa hủy và còn buổi chưa kết thúc. Ngày gửi theo `DD-MM-YYYY`, kiểm tra từ ngày ≤ đến ngày nếu nhập cả hai. Kéo để làm mới, cuộn đến cuối thì tải trang tiếp, có chỉ báo tải.
4. **Chi tiết sự kiện:** ảnh, tiêu đề, trạng thái, mô tả, người tạo (tên, email), danh sách buổi. Mỗi buổi: ngày, giờ, địa điểm, đã đăng ký/sức chứa, nhãn trạng thái, và nút theo cờ: **Đăng ký** (`can_register`) hoặc **Hủy đăng ký** (`can_cancel_registration`, có hộp thoại xác nhận). Buổi đã đăng ký hiện nhãn "Đã đăng ký". Sự kiện đã hủy có biểu ngữ rõ ràng nhưng vẫn cho hủy đăng ký nếu cờ cho phép. Hiện Sửa, Hủy sự kiện và Xóa theo từng cờ `can_edit`, `can_cancel_event` và `can_delete`. Hiện nút **Người đăng ký** ở từng buổi khi `creator.id == currentUser.id`, kể cả với sự kiện đã hủy hoặc buổi đã kết thúc.
5. **Đăng ký / hủy đăng ký:** `POST /schedules/{id}/registration` (đăng ký, body rỗng) và `PATCH /schedules/{id}/registration` với body đúng `{"status":"da_huy_dang_ky"}`. Sau khi xong, tải lại chi tiết và làm mới danh sách "Đã đăng ký". Không cập nhật lạc quan; chờ server rồi hiển thị kết quả.
6. **Đã đăng ký:** `GET /me/registrations`, mỗi sự kiện một thẻ, chỉ hiện các buổi người dùng còn đăng ký, kể cả khi buổi đã kết thúc hoặc sự kiện đã hủy. Trạng thái rỗng có nút "Khám phá sự kiện".
7. **Sự kiện của tôi:** `GET /me/events`; nút nổi "Tạo sự kiện".
8. **Tạo / sửa sự kiện:** một form dùng chung.
   - Trường: tiêu đề (3–120), mô tả bắt buộc (tối đa 3.000 ký tự), ảnh bìa (chọn từ thư viện, xem trước, thay, xóa; JPG/PNG/WebP tối đa 5.120 KiB, kiểm tra trước khi gửi; có thể dùng `image_picker` với `maxWidth: 1920` và `imageQuality: 85` để giảm kích thước. Kiểm tra định dạng và dung lượng thực tế của tệp sẽ tải lên, yêu cầu chọn ảnh khác nếu tệp vẫn vượt giới hạn), danh sách thẻ buổi (1–30): ngày, giờ bắt đầu, giờ kết thúc, địa điểm (≤200), sức chứa (1–1000). Thêm/xóa thẻ buổi. Mỗi ngày chỉ một buổi.
   - Kiểm tra phía app chỉ để gợi ý nhanh (bắt buộc, độ dài, kết thúc sau bắt đầu, ngày không trùng, bắt đầu ở tương lai theo giờ Việt Nam với buổi mới hoặc buổi còn sửa được). Quyết định cuối là của server; mọi lỗi server phải hiển thị đúng ô.
   - Sửa: nạp từ `GET /events/{id}`, gửi kèm `version`. Chỉ gửi trường thay đổi. Nếu có đổi lịch thì gửi **toàn bộ** `schedules`: buổi cũ giữ `id`, buổi mới bỏ `id`, buổi có trạng thái `dang_dien_ra` hoặc `da_ket_thuc` hiển thị **chỉ đọc** và được gửi lại nguyên giá trị các trường ghi (`id`, `date`, `start_time`, `end_time`, `location`, `capacity`), bỏ một buổi khỏi danh sách tức là yêu cầu xóa buổi (xác nhận trước; buổi còn đăng ký sẽ bị server từ chối).
   - Cách gửi: nếu không đổi ảnh dùng JSON (`POST /events` hoặc `PATCH /events/{id}`). Nếu chọn ảnh mới thì multipart: tạo bằng `POST /events`, sửa bằng `POST /events/{id}` kèm `_method=PATCH`; trường file là `image`, `schedules` là một trường văn bản chứa mảng JSON. Xóa ảnh: `remove_image:true` (JSON) hoặc `remove_image=1` (multipart). Chọn một thao tác ảnh mỗi lần gửi.
   - Thoát form khi đang có thay đổi chưa lưu thì hỏi xác nhận.
9. **Hủy sự kiện:** hộp thoại xác nhận nêu rõ hệ quả, gửi `PATCH /events/{id}` với JSON đúng `{"status":"da_huy"}`.
10. **Xóa sự kiện:** chỉ khi `can_delete`; `DELETE /events/{id}` body rỗng; xong về "Sự kiện của tôi" và làm mới.
11. **Người đăng ký:** `GET /schedules/{id}/registrations`, phân trang, hiện tên, email, thời điểm đăng ký, tổng số. Chỉ chủ sự kiện thấy nút vào màn này.
12. **Hồ sơ:** hiển thị hồ sơ từ `GET /me`. Dùng `PATCH /me` với JSON để sửa họ tên (`full_name`, 2–100 ký tự), địa chỉ (`address`, tối đa 255 ký tự) hoặc xóa ảnh (`remove_avatar: true`). Dùng `address: null` trong JSON để xóa địa chỉ. Khi tải ảnh mới, dùng `POST /me` với multipart và trường file `avatar` (có thể kèm `_method=PATCH`). Avatar áp dụng cùng giới hạn loại tệp và dung lượng với ảnh bìa. Trường bỏ qua giữ nguyên giá trị. Sau khi lưu, cập nhật người dùng trong `auth_provider`. Đặt nút **Đăng xuất** trong tab Hồ sơ từ GĐ1. Sau khi xác nhận, gọi `POST /logout` với body rỗng và xóa token cục bộ kể cả khi API báo lỗi.

Các màn trên phải phủ đủ UC01–UC17. Ở GĐ1, lập bảng đối chiếu màn hình ↔ UC theo `PHAM-VI.md` và đưa vào README mobile.

## 7. Quy tắc trải nghiệm
- Mọi màn dữ liệu có đủ 3 trạng thái: đang tải (skeleton hoặc vòng quay), rỗng (có hướng dẫn), lỗi (thông báo + "Thử lại").
- Hộp thoại xác nhận cho: đăng xuất, hủy đăng ký, hủy sự kiện, xóa sự kiện, xóa buổi, thoát form chưa lưu.
- Khóa nút khi đang gửi. Bàn phím không che ô nhập (cuộn được).
- Sau thao tác ghi, làm mất hiệu lực (invalidate) các provider liên quan: chi tiết, Khám phá, Đã đăng ký, Sự kiện của tôi.
- Ảnh thay thế khi không có hoặc tải lỗi. Văn bản dài cắt dòng hợp lý, không tràn.
- Tối thiểu: nhãn trợ năng cho nút biểu tượng, vùng chạm ≥48dp, tương phản đủ ở cả chế độ sáng và tối.

## 8. Kiểm thử
- Unit test: phân tích/định dạng ngày giờ (gồm ngày sai như 31-02), ánh xạ lỗi API → `ApiException` và thông báo, `fromJson` theo response của từng endpoint ở mục 5, gồm ca Khám phá có `representative_schedule` và ca danh sách cá nhân/chi tiết chỉ có `schedules`, hàm dựng body tạo/sửa (đúng `schedules` giữ `id`, đúng `remove_image`).
- Widget test: form đăng nhập hiện lỗi từ server; thẻ buổi chỉ hiện nút theo cờ `can_*`; form sự kiện khóa buổi chỉ đọc.
- Dùng `mocktail` thay repository; không gọi mạng thật trong test.
- Thử thủ công theo mục 10 trên emulator và, nếu có, điện thoại thật.

## 9. Giai đoạn (dừng chờ OK sau mỗi giai đoạn)
- **GĐ1 Nền tảng + tài khoản:** thiết lập nền tảng trên dự án Flutter hiện có, thêm theme, router, cấu hình môi trường, lớp API và xử lý lỗi. Làm màn Splash, Đăng nhập, Đăng ký và tab Hồ sơ tối giản có nút Đăng xuất. Lưu token và chạy test cho lớp lõi. Nghiệm thu khi đăng nhập được bằng `user1@eventhub.test`, mở lại app vẫn giữ phiên hợp lệ, token hết hạn hoặc sai đưa về Đăng nhập, và đăng xuất xóa phiên cục bộ.
- **GĐ2 Khám phá + chi tiết:** danh sách, tìm, lọc, phân trang, chi tiết (chưa có nút ghi). Nghiệm thu khi danh sách mặc định hiển thị các sự kiện chưa hủy còn buổi chưa kết thúc. Lọc `da_ket_thuc` thấy "Gặp gỡ Cộng đồng", lọc `da_huy` thấy hai sự kiện đã hủy trong dữ liệu demo nguyên trạng.
- **GĐ3 Đăng ký:** đăng ký/hủy đăng ký từng buổi, tab "Đã đăng ký". Nghiệm thu khi buổi đã đầy ẩn nút Đăng ký, luồng đăng ký → hủy → đăng ký lại hoạt động, và test mô phỏng `SCHEDULE_FULL` xác nhận app tải lại chi tiết khi chỗ cuối vừa được người khác lấy.
- **GĐ4 Sự kiện của tôi + tạo:** danh sách, form tạo kèm lịch và ảnh, ánh xạ lỗi vào ô. Nghiệm thu khi owner tạo được sự kiện 2 buổi kèm ảnh bìa và thấy ngay trong "Sự kiện của tôi" và "Khám phá", test mô phỏng phản hồi `422 VALIDATION_FAILED` có `errors["schedules.0.capacity"]` xác nhận thông báo hiện ở ô **Sức chứa** của buổi đầu tiên, và test cho `event_request_builder` đạt.
- **GĐ5 Sửa, hủy, xóa, người đăng ký:** form sửa với buổi chỉ đọc và `version`, hủy, xóa, danh sách người đăng ký. Nghiệm thu khi sửa lệch `version` hiển thị hộp thoại tải lại, "Seminar Đã hủy còn đăng ký" ẩn nút Xóa cho tới khi người cuối hủy đăng ký và chủ tải lại dữ liệu, còn "Buổi giao lưu Đã hủy" có thể xóa ngay. Kiểm tra xử lý `EVENT_HAS_ACTIVE_REGISTRATIONS` bằng test với response mô phỏng.
- **GĐ6 Hồ sơ + hoàn thiện:** sửa hồ sơ/ảnh, rà trạng thái tải/rỗng/lỗi, chế độ tối, README mobile, build APK release với `flutter build apk --release --dart-define=API_BASE_URL=https://eventhub.example.com`. Chỉ làm bước release khi backend đã triển khai HTTPS: thay URL ví dụ bằng URL thật rồi thử kết nối. Nếu demo local qua LAN, dùng APK debug theo mục 3. Nghiệm thu khi sửa hồ sơ, đổi và xóa avatar hoạt động, ba trạng thái tải/rỗng/lỗi có đủ ở mọi màn dữ liệu, chế độ tối không lỗi hiển thị, và chạy trọn kịch bản mục 10 trên emulator hoặc điện thoại thật.

## 10. Kịch bản demo (nghiệm thu cuối)
Tài khoản demo gồm `owner@eventhub.test`, `user1@eventhub.test` và `user2@eventhub.test`. Ba tài khoản seed dùng mật khẩu `password123`.
1. user1: đăng nhập → tìm "hội thảo" → đăng ký buổi → vào "Đã đăng ký" thấy → hủy → đăng ký lại.
2. user1 mở "Thực hành Thiết kế API", kiểm tra nhãn **Đã đầy**, số chỗ còn lại bằng 0 và nút **Đăng ký** bị ẩn. Để thử `SCHEDULE_FULL` qua giao diện, chủ tạo một buổi tương lai có sức chứa 1 và chưa có đăng ký. Mở chi tiết bằng hai tài khoản tham gia, để tài khoản thứ nhất lấy chỗ cuối, rồi bấm đăng ký từ màn chi tiết cũ trên tài khoản thứ hai. App báo hết chỗ và tải lại chi tiết.
3. owner: tạo sự kiện có 2 buổi và ảnh bìa → thấy trong "Sự kiện của tôi" và "Khám phá".
4. owner: sửa mô tả; mở hai máy cùng sửa để tái hiện `EVENT_VERSION_CONFLICT`.
5. owner: xem người đăng ký một buổi.
6. owner hủy sự kiện vừa tạo khi còn buổi chưa bắt đầu. Sau đó mở "Seminar Đã hủy còn đăng ký" từ tab **Sự kiện của tôi** và kiểm tra nút **Xóa** bị ẩn. user1 mở sự kiện từ tab **Đã đăng ký** và hủy đăng ký còn lại. owner tải lại chi tiết, kiểm tra nút **Xóa** xuất hiện và xóa sự kiện.
7. Mất mạng giữa chừng hiện thông báo kết nối, không văng app.
8. Đăng xuất rồi mở lại app về Đăng nhập.

Để khôi phục dữ liệu mẫu trước buổi trình bày, xác nhận `DB_DATABASE` trỏ đến CSDL demo riêng rồi mới chạy `php artisan migrate:fresh --seed`. Lệnh xóa toàn bộ bảng và dữ liệu của CSDL đích.

Một số mô tả từ `DemoSeeder` hiện nhắc đến sinh viên hoặc trường. Dùng dữ liệu đó để kiểm tra các trạng thái ở môi trường dev. Khi trình bày, chuẩn bị sự kiện có nội dung trung tính trên CSDL demo riêng. App hiển thị nội dung sự kiện do API trả về nguyên văn.

## 11. Giao nộp
- Mã nguồn Flutter, `README.md` (cách chạy emulator và điện thoại thật, `--dart-define`, build APK, khắc phục lỗi thường gặp: `INTERNET`, cleartext, IP LAN, tường lửa cổng 8000), bảng "Quyết định phát sinh", mục "Sai lệch API" nếu có.
- Giữ chuỗi bí mật và APK ký thật ngoài Git.
- Nếu quá trình triển khai phát sinh thay đổi về nghiệp vụ, hợp đồng API hoặc phạm vi đã được người dùng chấp thuận, cập nhật mục liên quan trong `prompt-mobile.md` cùng với thay đổi mã. Ghi quyết định hoặc sai lệch phù hợp trong báo cáo giai đoạn và README mobile.