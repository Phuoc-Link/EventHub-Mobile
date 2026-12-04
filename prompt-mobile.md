# Đặc tả ứng dụng di động EventHub (Flutter, Android)

Ứng dụng di động cho đề tài niên luận "Ứng dụng quản lý và đăng ký sự kiện". Ứng dụng là công cụ chung, không gắn với một trường: không dùng chữ "sinh viên", mã số sinh viên, logo hay tên trường trong giao diện, văn bản và dữ liệu mẫu của app. Backend Laravel đã hoàn thành. Ứng dụng này chỉ là client của REST API đó. Quy tắc làm việc nằm trong `AGENTS.md`. Giao diện triển khai theo mục 12. Không có mockup đi kèm; nếu người dùng đính kèm ảnh thiết kế thì ảnh đó được ưu tiên khi khác với mục 12.

## 1. Phạm vi
Làm UC01–UC18 trên Android. Nguồn tài liệu: ưu tiên bản chép cục bộ trong `../backend/` nếu có; nếu không có thì dùng các liên kết dưới đây; nếu không mở được liên kết (ví dụ repo private) thì báo người dùng đính kèm file, không đoán nội dung. Dùng số hiệu UC theo [PHAM-VI.md của backend](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/PHAM-VI.md). Đối chiếu endpoint và cấu trúc JSON với [README backend](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/README.md) và [routes/api.php](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/routes/api.php). Quy tắc nghiệp vụ theo mục 3 của [prompt-backend.md](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/prompt-backend.md).

Phạm vi chức năng gồm các nhóm sau.
- Tài khoản: đăng ký, đăng nhập, đăng xuất, xem và sửa hồ sơ (kèm ảnh đại diện).
- Người tham gia: khám phá, tìm và lọc sự kiện, xem chi tiết, đăng ký từng buổi, hủy đăng ký, xem sự kiện đã đăng ký.
- Chủ sự kiện: tạo, sửa (kèm lịch nhiều buổi và ảnh bìa), hủy sự kiện, xóa sự kiện đã hủy, xem danh sách người đăng ký từng buổi, xem sự kiện của tôi.

Ngoài phạm vi: chế độ ngoại tuyến, thông báo đẩy, QR, thêm vào lịch, iOS, máy tính bảng, quên mật khẩu, đa ngôn ngữ (chỉ tiếng Việt).

## 2. Công nghệ
- Flutter stable đang cài trên máy, Dart null-safety. Chỉ Android.
- `flutter_riverpod` (không dùng sinh mã), `go_router`, `dio`, `flutter_secure_storage`, `image_picker`, `cached_network_image`, `flutter_localizations` (SDK) và `intl`. Thư viện test: `flutter_test`, `mocktail`.
- Gọi `initializeDateFormatting('vi')` trước khi dùng `intl`. Trong `MaterialApp.router`, đặt `locale: Locale('vi')`, `supportedLocales: [Locale('vi')]` và `localizationsDelegates: GlobalMaterialLocalizations.delegates` để bộ chọn ngày giờ hiển thị tiếng Việt.
- Model viết tay (`fromJson`), không dùng freezed/json_serializable.
- Material 3, hỗ trợ sáng và tối. Dùng một cấu hình theme chung với màu, chữ, khoảng cách và bố cục theo mục 12. Dựng `ColorScheme` từ bảng màu ở mục 12.1, không dùng `fromSeed`.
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
│   │   └── main_shell.dart           # bốn tab StatefulShellRoute và nút tạo ở giữa thanh dưới
│   ├── storage/token_storage.dart    # flutter_secure_storage
│   ├── theme/app_theme.dart
│   ├── utils/
│   │   ├── date_formatter.dart       # phân tích chặt và định dạng DD-MM-YYYY, HH:mm:ss; hiển thị dd/MM/yyyy, HH:mm
│   │   └── toast_helper.dart         # toast trượt từ trên xuống, theo mục 12.7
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
- Khai báo quyền `INTERNET` trong manifest chính của Android. Chỉ bật `usesCleartextTraffic` trong manifest debug để chạy với backend local. Mặc định nghiệm thu và demo bằng `flutter run` hoặc APK debug kết nối backend local qua LAN. Chỉ build và nghiệm thu APK release khi người dùng đã triển khai backend HTTPS. Để tạo APK debug kết nối backend HTTP qua LAN, dùng `flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.10:8000` và ghi cách chạy trong README.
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
| 403 `FORBIDDEN` | Toast dùng `message` của máy chủ |
| 404 `NOT_FOUND` | Màn "Không tìm thấy", nút quay lại; nếu đang ở danh sách thì làm mới |
| 422 `INVALID_CREDENTIALS` | Hiện dưới form đăng nhập, không phân biệt email hay mật khẩu sai |
| 422 `VALIDATION_FAILED` | Gắn `errors[field][0]` vào đúng ô nhập. Khóa lịch dạng `schedules.0.capacity` gắn vào ô tương ứng của thẻ buổi thứ 0 |
| 429 `TOO_MANY_REQUESTS` | Đọc header `Retry-After`, hiện "Thử lại sau N giây", khóa nút tương ứng trong thời gian đó |
| 413 `PAYLOAD_TOO_LARGE` | "Tệp quá lớn". Dựa vào HTTP status kể cả khi máy chủ trả body ngoài định dạng JSON |
| 500 `INTERNAL_ERROR` và lỗi khác | Thông báo chung. Cho thử lại với thao tác đọc. Nếu `POST /events` bị timeout, mất kết nối khi đang gửi hoặc trả lỗi 5xx, giữ dữ liệu form, báo **Chưa xác nhận được kết quả** và hướng dẫn kiểm tra tab **Quản lý sự kiện** trước khi gửi lại. Không tự gửi lại yêu cầu tạo sự kiện. Dùng hộp thoại cho thông báo này, không dùng toast tự ẩn. |
| 409 | Xem bảng mã 409 bên dưới |

Mã 409 (hiện `message` của máy chủ, kèm hành động):

| Mã | Hành động của app |
|---|---|
| `SCHEDULE_FULL` | Tải lại chi tiết sự kiện để cập nhật số chỗ |
| `SCHEDULE_NOT_EDITABLE`, `SCHEDULE_ALREADY_STARTED` | Tải lại chi tiết và cập nhật nút theo cờ mới. Với buổi vừa bắt đầu, cập nhật trạng thái chỉ đọc trong form sửa |
| `EVENT_VERSION_CONFLICT` | Hộp thoại "Sự kiện vừa được thay đổi", nút "Tải lại dữ liệu mới" (nạp lại form từ server, nêu rõ phần đang nhập sẽ mất) |
| `EVENT_CANCELLED`, `EVENT_LOCKED` | Tải lại chi tiết và cập nhật các nút. Nếu lỗi xảy ra khi lưu form sửa, báo lý do trước khi đóng form |
| `SCHEDULE_HAS_ACTIVE_REGISTRATIONS`, `CAPACITY_BELOW_ACTIVE_REGISTRATIONS` | Gắn lỗi vào buổi liên quan nếu xác định được, nếu không hiện toast lỗi |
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

- `Schedule` trong chi tiết và danh sách cá nhân gồm `id`, `date`, `start_time`, `end_time`, `location`, `capacity`, `registered_count`, `remaining_slots`, `status`, `my_registration`, `can_register`, `can_cancel_registration`. `my_registration` là `null` nếu người dùng chưa từng đăng ký buổi đó. Nếu đã từng đăng ký rồi hủy thì là bản ghi có `status = da_huy_dang_ky`, không phải `null`. Chỉ hiện nhãn **Đã đăng ký** khi `status = da_dang_ky`. Buổi đã hủy đăng ký mà `can_register = true` thì nút là **Đăng ký lại**.
- `Schedule.google_place_id` là mã địa điểm Google tùy chọn, có thể `null`. Chấp nhận phản hồi cũ thiếu trường. `location` là địa chỉ và chỉ dẫn do chủ sự kiện cung cấp, hiển thị trực tiếp cho người tham dự.
- `Registration` gồm `id`, `schedule_id`, `status`, `registered_at`, `cancelled_at`. `cancelled_at` là `null` khi đăng ký còn hiệu lực.
- `Notification` gồm `id`, `type`, `message`, `schedule_id?`, `event_id?`, `created_at`, `read_at?`. `read_at = null` nghĩa là chưa đọc. `type` gồm `schedule_registered`, `event_cancelled`, `schedule_updated`.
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
Điều hướng: `go_router` có redirect theo trạng thái đăng nhập. Bốn tab chính gồm **Khám phá**, **Đã đăng ký**, **Quản lý sự kiện** và **Hồ sơ**. Nút **+** mở form tạo từ giữa thanh điều hướng. Xem mục 12 để triển khai bố cục từng màn.

1. **Khởi động (splash):** đọc token; nếu có thì gọi `GET /me` để xác thực. 401 → Đăng nhập. Lỗi mạng → màn thử lại, không xóa token.
2. **Đăng nhập / Đăng ký:** kiểm tra định dạng phía app (email hợp lệ, mật khẩu không rỗng), lỗi chi tiết lấy từ server. Ẩn/hiện mật khẩu. Đăng ký thành công → Đăng nhập với email điền sẵn. Form đăng ký gửi `full_name` (2–100 ký tự sau khi cắt khoảng trắng), `email` (tối đa 254 ký tự), `password` (ít nhất 8 ký tự, tối đa 72 byte UTF-8) và `password_confirmation` khớp mật khẩu. Đối chiếu với [RegisterRequest.php](https://github.com/Phuoc-Link/EventHub-Backend/blob/main/app/Http/Requests/V1/Auth/RegisterRequest.php).
3. **Khám phá:** danh sách thẻ sự kiện (ảnh bìa hoặc ảnh thay thế, tiêu đề, nhãn trạng thái, ngày giờ và địa điểm buổi đại diện). Ô tìm kiếm (debounce 400 ms, `q`), nút lọc mở bottom sheet gồm `status`, `start_date` và `end_date`. Các giá trị lọc trạng thái là `mo_dang_ky`, `dong_dang_ky`, `da_ket_thuc` và `da_huy`. Khi bỏ chọn, bỏ tham số `status` để lấy phạm vi mặc định gồm sự kiện chưa hủy và còn buổi chưa kết thúc. Ngày gửi theo `DD-MM-YYYY`, kiểm tra từ ngày ≤ đến ngày nếu nhập cả hai. Kéo để làm mới, cuộn đến cuối thì tải trang tiếp, có chỉ báo tải. Quy tắc lọc nhanh theo ngày và bố cục thẻ nằm ở mục 12.4.
4. **Chi tiết sự kiện:** gọi `GET /events/{id}`. Hiển thị ảnh, tiêu đề, trạng thái, lịch trình chọn theo ngày, mô tả và ảnh, tên, email người tổ chức. Nút **Đăng ký** hoặc **Hủy đăng ký** nằm ở thanh cuối màn hình và theo cờ của ngày đang chọn. Sự kiện đã hủy vẫn cho hủy đăng ký nếu cờ cho phép. Nút **Người đăng ký** của ngày đang chọn chỉ hiện cho chủ sự kiện (`creator.id == currentUser.id`), kể cả khi sự kiện đã hủy hoặc ngày đã kết thúc. Nút **Sửa sự kiện**, **Hủy sự kiện**, **Xóa sự kiện** nằm cuối nội dung cuộn, theo từng cờ tương ứng. Xem chi tiết bố cục ở mục 12.5.
5. **Đăng ký / hủy đăng ký:** `POST /schedules/{id}/registration` (đăng ký, body rỗng) và `PATCH /schedules/{id}/registration` với body đúng `{"status":"da_huy_dang_ky"}`. Sau khi xong, tải lại chi tiết và làm mới danh sách "Đã đăng ký". Không cập nhật lạc quan; chờ server rồi hiển thị kết quả.
6. **Đã đăng ký:** `GET /me/registrations`, mỗi sự kiện một thẻ, chỉ hiện các buổi người dùng còn đăng ký, kể cả khi buổi đã kết thúc hoặc sự kiện đã hủy. Trạng thái rỗng có nút "Khám phá sự kiện".
7. **Quản lý sự kiện:** `GET /me/events`. Mở form tạo bằng nút **+** ở giữa thanh điều hướng.
8. **Tạo / sửa sự kiện:** một form dùng chung.
   - Trường: tiêu đề (3–120), mô tả bắt buộc (tối đa 3.000 ký tự), ảnh bìa (chọn từ thư viện, xem trước, thay, xóa; JPG/PNG/WebP tối đa 5.120 KiB, kiểm tra trước khi gửi; có thể dùng `image_picker` với `maxWidth: 1920` và `imageQuality: 85` để giảm kích thước. Kiểm tra định dạng và dung lượng thực tế của tệp sẽ tải lên, yêu cầu chọn ảnh khác nếu tệp vẫn vượt giới hạn), danh sách thẻ buổi (1–30): ngày, giờ bắt đầu, giờ kết thúc, địa điểm (≤200), sức chứa (1–1000). Thêm/xóa thẻ buổi. Mỗi ngày chỉ một buổi.
   - Kiểm tra phía app chỉ để gợi ý nhanh (bắt buộc, độ dài, kết thúc sau bắt đầu, ngày không trùng, bắt đầu ở tương lai theo giờ Việt Nam với buổi mới hoặc buổi còn sửa được). Quyết định cuối là của server; mọi lỗi server phải hiển thị đúng ô.
   - Sửa: nạp từ `GET /events/{id}`, gửi kèm `version`. Chỉ gửi trường thay đổi. Nếu có đổi lịch thì gửi **toàn bộ** `schedules`: buổi cũ giữ `id`, buổi mới bỏ `id`, buổi có trạng thái `dang_dien_ra` hoặc `da_ket_thuc` hiển thị **chỉ đọc** và được gửi lại nguyên giá trị các trường ghi (`id`, `date`, `start_time`, `end_time`, `location`, `capacity`), bỏ một buổi khỏi danh sách tức là yêu cầu xóa buổi (xác nhận trước; buổi còn đăng ký sẽ bị server từ chối).
   - Cách gửi: nếu không đổi ảnh dùng JSON (`POST /events` hoặc `PATCH /events/{id}`). Nếu chọn ảnh mới thì multipart: tạo bằng `POST /events`, sửa bằng `POST /events/{id}` kèm `_method=PATCH`; trường file là `image`, `schedules` là một trường văn bản chứa mảng JSON. Xóa ảnh: `remove_image:true` (JSON) hoặc `remove_image=1` (multipart). Chọn một thao tác ảnh mỗi lần gửi.
   - Thoát form khi đang có thay đổi chưa lưu thì hỏi xác nhận.
   - Mỗi buổi có nút **Tìm địa điểm**. Bảng tìm kiếm trong EventHub gọi `POST /places/autocomplete` với `query` từ 3 đến 200 ký tự. Hiển thị gợi ý và ghi nguồn **Google Maps**. Chọn kết quả gắn `google_place_id` với buổi đang sửa. Chủ nhập địa chỉ, phòng hoặc cổng vào ở ô **Địa điểm**, tối đa 200 ký tự. Hiển thị trạng thái tải, không có gợi ý và lỗi, đồng thời giữ ô nhập tay khi thiếu cấu hình Google hoặc mất mạng.
   - Khi có đổi lịch, gửi mã Google cùng từng buổi đã liên kết và giữ nguyên mã của buổi chỉ đọc. Gửi `google_place_id: null` khi bỏ một liên kết đang có. Khi đổi nội dung địa điểm cũ mà chưa chọn lại, gỡ mã cũ để tránh chỉ đường sai. Nội dung gợi ý chỉ hiển thị khi tìm và chọn, không ghi vào CSDL.
9. **Hủy sự kiện:** hộp thoại xác nhận nêu rõ hệ quả, gửi `PATCH /events/{id}` với JSON đúng `{"status":"da_huy"}`.
10. **Xóa sự kiện:** chỉ khi `can_delete`; `DELETE /events/{id}` body rỗng; xong về tab **Quản lý sự kiện** và làm mới.
11. **Người đăng ký:** `GET /schedules/{id}/registrations`, phân trang, hiển thị bảng họ tên, email, thời điểm đăng ký và tổng số ở góc trên bên phải theo mục 12.5. Chỉ chủ sự kiện thấy nút vào màn này.
12. **Hồ sơ:** hiển thị hồ sơ từ `GET /me`. Dùng `PATCH /me` với JSON để sửa họ tên (`full_name`, 2–100 ký tự), địa chỉ (`address`, tối đa 255 ký tự) hoặc xóa ảnh (`remove_avatar: true`). Dùng `address: null` trong JSON để xóa địa chỉ. Khi tải ảnh mới, dùng `POST /me` với multipart và trường file `avatar` (có thể kèm `_method=PATCH`). Avatar áp dụng cùng giới hạn loại tệp và dung lượng với ảnh bìa. Trường bỏ qua giữ nguyên giá trị. Sau khi lưu, cập nhật người dùng trong `auth_provider`. Đặt nút **Đăng xuất** trong tab Hồ sơ từ GĐ1. Sau khi xác nhận, gọi `POST /logout` với body rỗng và xóa token cục bộ kể cả khi API báo lỗi.

13. **Thông báo trong app:** chuông cạnh ảnh đại diện mở danh sách `GET /notifications?page=...`. Số chưa đọc từ `GET /notifications/unread-count`, lấy lại khi mở app, quay lại app hoặc mở chuông. Danh sách mới nhất trước, hỗ trợ phân trang và làm mới. Khi bấm thông báo đăng ký hoặc đổi lịch còn đủ mã đích, gọi `PATCH /notifications/{id}/read` để đánh dấu đã đọc và lấy liên kết hiện tại. Chỉ mở sự kiện và chọn buổi nếu phản hồi vẫn còn đủ mã đích. Thông báo hủy và thông báo mất buổi chỉ hiển thị nội dung. Nút **Đánh dấu tất cả đã đọc** gọi `PATCH /notifications/read-all` và cập nhật số chưa đọc.

Các màn trên phải phủ đủ UC01–UC18. Bảng đối chiếu màn hình ↔ UC theo `PHAM-VI.md` nằm trong README mobile.

## 7. Quy tắc trải nghiệm
- Mọi màn dữ liệu có đủ 3 trạng thái: đang tải (skeleton hoặc vòng quay), rỗng (có hướng dẫn), lỗi (thông báo + "Thử lại").
- Hộp thoại xác nhận cho: đăng xuất, hủy đăng ký, hủy sự kiện, xóa sự kiện, xóa buổi, thoát form chưa lưu.
- Khóa nút khi đang gửi. Bàn phím không che ô nhập (cuộn được).
- Sau thao tác ghi, làm mất hiệu lực (invalidate) các provider liên quan: chi tiết, Khám phá, Đã đăng ký và Quản lý sự kiện. Toast hiển thị theo mục 12.7.
- Ảnh thay thế khi không có hoặc tải lỗi. Văn bản dài cắt dòng hợp lý, không tràn.
- Tối thiểu: nhãn trợ năng cho nút biểu tượng, vùng chạm ≥48dp, tương phản đủ ở cả chế độ sáng và tối.

## 8. Kiểm thử
- Unit test: phân tích/định dạng ngày giờ (gồm ngày sai như 31-02), ánh xạ lỗi API → `ApiException` và thông báo, `fromJson` theo response của từng endpoint ở mục 5, gồm ca Khám phá có `representative_schedule` và ca danh sách cá nhân/chi tiết chỉ có `schedules`, hàm dựng body tạo/sửa (đúng `schedules` giữ `id`, đúng `remove_image`).
- Unit test thêm: interceptor (`401` ở endpoint cần xác thực gọi `onUnauthorized`, `401` ở `/login` thì không), `paginated_notifier` (tải thêm thì nối, làm mới thì thay, lỗi giữa chừng giữ danh sách cũ và cho thử lại), tính khoảng ngày của **Hôm nay**, **Ngày mai**, **Cuối tuần** gồm trường hợp hôm nay là thứ Bảy và Chủ nhật, và công thức STT.
- Widget test: form đăng nhập hiện lỗi từ server; thanh thao tác chi tiết hiện đúng nhãn cho các ca **Đã đầy**, **Đang diễn ra**, **Bạn đã đăng ký**, **Đăng ký lại**; thẻ buổi chỉ hiện nút theo cờ `can_*`; form sự kiện khóa buổi chỉ đọc.
- Dùng `mocktail` thay repository; không gọi mạng thật trong test.
- Thử thủ công theo mục 10 trên emulator và, nếu có, điện thoại thật.

## 9. Giai đoạn (dừng chờ OK sau mỗi giai đoạn)
- **GĐ1 Nền tảng + tài khoản:** thiết lập nền tảng trên dự án Flutter hiện có, thêm theme, router, cấu hình môi trường, lớp API và xử lý lỗi. Làm bảng màu, theme sáng/tối, toast, khung thanh điều hướng (nút **+** chưa mở form), màn Splash, Đăng nhập, Đăng ký và tab Hồ sơ tối giản có nút Đăng xuất. Lưu token và chạy test cho lớp lõi. Nghiệm thu khi đăng nhập được bằng `user1@eventhub.test`, mở lại app vẫn giữ phiên hợp lệ, token hết hạn hoặc sai đưa về Đăng nhập, và đăng xuất xóa phiên cục bộ.
- **GĐ2 Khám phá + chi tiết:** danh sách, tìm, hàng lọc nhanh theo ngày, bảng lọc nâng cao, phân trang, chi tiết có bộ chọn ngày và thanh thao tác (chưa có nút ghi). Chạy `php artisan migrate:fresh --seed` ngay trước khi nghiệm thu vì trạng thái "đang diễn ra" của dữ liệu mẫu chỉ đúng trong khoảng giờ đã seed. Nghiệm thu khi danh sách mặc định hiển thị các sự kiện chưa hủy còn buổi chưa kết thúc. Lọc `da_ket_thuc` thấy "Gặp gỡ Cộng đồng", lọc `da_huy` thấy hai sự kiện đã hủy trong dữ liệu demo nguyên trạng.
- **GĐ3 Đăng ký:** đăng ký/hủy đăng ký từng buổi, tab "Đã đăng ký". Nghiệm thu khi buổi đã đầy ẩn nút Đăng ký, luồng đăng ký → hủy → đăng ký lại hoạt động, và test mô phỏng `SCHEDULE_FULL` xác nhận app tải lại chi tiết khi chỗ cuối vừa được người khác lấy.
- **GĐ4 Quản lý sự kiện + tạo:** danh sách, form tạo kèm lịch và ảnh, bộ chọn ngày chặn ngày quá khứ, ánh xạ lỗi vào ô. Nghiệm thu khi owner tạo được sự kiện 2 buổi kèm ảnh bìa và thấy ngay trong **Quản lý sự kiện** và **Khám phá**, test mô phỏng phản hồi `422 VALIDATION_FAILED` có `errors["schedules.0.capacity"]` xác nhận thông báo hiện ở ô **Sức chứa** của buổi đầu tiên, và test cho `event_request_builder` đạt.
- **GĐ5 Sửa, hủy, xóa, người đăng ký:** form sửa với buổi chỉ đọc và `version`, hủy, xóa, bảng người đăng ký theo mục 12.5. Nghiệm thu khi sửa lệch `version` hiển thị hộp thoại tải lại, "Seminar Đã hủy còn đăng ký" ẩn nút Xóa cho tới khi người cuối hủy đăng ký và chủ tải lại dữ liệu, còn "Buổi giao lưu Đã hủy" có thể xóa ngay. Kiểm tra xử lý `EVENT_HAS_ACTIVE_REGISTRATIONS` bằng test với response mô phỏng.
- **GĐ6 Hồ sơ + hoàn thiện:** sửa hồ sơ/ảnh, rà trạng thái tải/rỗng/lỗi, chế độ tối, README mobile, build APK release với `flutter build apk --release --dart-define=API_BASE_URL=https://eventhub.example.com`. Chỉ làm bước release khi backend đã triển khai HTTPS: thay URL ví dụ bằng URL thật rồi thử kết nối. Nếu demo local qua LAN, dùng APK debug theo mục 3. Nghiệm thu khi sửa hồ sơ, đổi và xóa avatar hoạt động, ba trạng thái tải/rỗng/lỗi có đủ ở mọi màn dữ liệu, chế độ tối không lỗi hiển thị, và chạy trọn kịch bản mục 10 trên emulator hoặc điện thoại thật.

## 10. Kịch bản demo (nghiệm thu cuối)
Tài khoản demo gồm `owner@eventhub.test`, `user1@eventhub.test` và `user2@eventhub.test`. Ba tài khoản seed dùng mật khẩu `password123`.
1. user1: đăng nhập → tìm "hội thảo" → đăng ký buổi → vào "Đã đăng ký" thấy → hủy → đăng ký lại.
2. user1 mở "Thực hành Thiết kế API", kiểm tra nhãn **Đã đầy**, số chỗ còn lại bằng 0 và nút **Đăng ký** bị ẩn. Để thử `SCHEDULE_FULL` qua giao diện, chủ tạo một buổi tương lai có sức chứa 1 và chưa có đăng ký. Mở chi tiết buổi đó bằng `user1` trong app và giữ nguyên màn hình. Dùng Thunder Client hoặc curl đăng ký buổi đó bằng `user2` để lấy chỗ cuối. Quay lại app và bấm **Đăng ký**. App báo hết chỗ và tải lại chi tiết. Không cần hai thiết bị.
3. owner: tạo sự kiện có 2 buổi và ảnh bìa → thấy trong **Quản lý sự kiện** và **Khám phá**.
4. owner: mở form sửa một sự kiện trong app và giữ nguyên. Dùng Thunder Client hoặc curl gửi `PATCH` đổi mô tả sự kiện đó với `version` hiện tại. Quay lại app, sửa và bấm lưu để tái hiện `EVENT_VERSION_CONFLICT`. Không cần hai thiết bị.
5. owner: xem người đăng ký một buổi.
6. owner hủy sự kiện vừa tạo khi còn buổi chưa bắt đầu. Sau đó mở "Seminar Đã hủy còn đăng ký" từ tab **Quản lý sự kiện** và kiểm tra nút **Xóa** bị ẩn. user1 mở sự kiện từ tab **Đã đăng ký** và hủy đăng ký còn lại. owner tải lại chi tiết, kiểm tra nút **Xóa** xuất hiện và xóa sự kiện.
7. Mất mạng giữa chừng hiện thông báo kết nối, không văng app.
8. Đăng xuất rồi mở lại app về Đăng nhập.

Để khôi phục dữ liệu mẫu trước buổi trình bày, xác nhận `DB_DATABASE` trỏ đến CSDL demo riêng rồi mới chạy `php artisan migrate:fresh --seed`. Lệnh xóa toàn bộ bảng và dữ liệu của CSDL đích.

Một số mô tả từ `DemoSeeder` hiện nhắc đến sinh viên hoặc trường. Dùng dữ liệu đó để kiểm tra các trạng thái ở môi trường dev. Khi trình bày, chuẩn bị sự kiện có nội dung trung tính trên CSDL demo riêng. App hiển thị nội dung sự kiện do API trả về nguyên văn.

## 11. Giao nộp
- Mã nguồn Flutter, `README.md` (cách chạy emulator và điện thoại thật, `--dart-define`, build APK, khắc phục lỗi thường gặp: `INTERNET`, cleartext, IP LAN, tường lửa cổng 8000), bảng "Quyết định phát sinh", mục "Sai lệch API" nếu có.
- Giữ chuỗi bí mật và APK ký thật ngoài Git.
- Nếu quá trình triển khai phát sinh thay đổi về nghiệp vụ, hợp đồng API hoặc phạm vi đã được người dùng chấp thuận, cập nhật mục liên quan trong `prompt-mobile.md` cùng với thay đổi mã. Ghi quyết định hoặc sai lệch phù hợp trong báo cáo giai đoạn và README mobile.

## 12. Đặc tả giao diện EventHub

Triển khai theo bố cục, thứ tự thành phần và nhãn tiếng Việt bên dưới. Dùng dữ liệu API và các cờ thao tác ở mục 4–6. Khi màn hình hẹp, ưu tiên giữ thứ tự nội dung, khả năng cuộn và vùng chạm.

### 12.1. Màu, chữ và bố cục chung

- Giữ Material 3, dùng Roboto và màu tím EventHub. Dùng các màu dưới đây làm màu giao diện. Khi tạo theme, gán rõ các màu này vào vai trò tương ứng của `ColorScheme`. Màu lỗi, thành công, cảnh báo và thông tin dùng cho toast, nhãn trạng thái và thông báo lỗi tại ô.
- Lề ngang màn hình 16 dp, khoảng cách thường giữa các phần 12 hoặc 16 dp. Thẻ ảnh bo góc 16 dp, ô nhập và nút thường bo góc 12 dp. Vùng chạm tối thiểu 48 × 48 dp kể cả nút biểu tượng. Cho phép tiêu đề và nội dung xuống dòng khi cỡ chữ hệ thống tăng.
- Tên sự kiện trong danh sách cỡ 17 sp, đậm và tối đa hai dòng. Tên sự kiện trong chi tiết cỡ 24 sp, đậm và có thể xuống dòng đầy đủ. Tiêu đề nhóm cỡ 16 sp, nội dung phụ cỡ 13 sp. Ngày giờ hiển thị theo mục 4.
- Logo EventHub dùng biểu tượng bốn cánh màu trắng trên nền tím. Trên thanh trên cùng dùng kích thước 26 dp. Trên Đăng nhập và Đăng ký dùng 56 dp, bo góc 17 dp. Vẽ logo bằng code (`CustomPainter` hoặc widget), không cần file ảnh. Nếu người dùng đính kèm file logo thì dùng file đó.

| Vai trò màu | Sáng | Tối |
|---|---|---|
| Nền màn hình | `#FAF9FD` | `#1E192B` |
| Thẻ và thanh công cụ | `#FFFFFF` | `#282136` |
| Chữ chính | `#251F36` | `#FBF4FF` |
| Chữ phụ | `#665F76` | `#CEBFDB` |
| Viền và đường phân cách | `#E6E0EE` | `#443950` |
| Nút chính và mục đã chọn | `#603BC6` | `#CBB6FF` |
| Chữ trên nút chính | `#FFFFFF` | `#23183A` |
| Nền tím nhạt | `#EFE9FF` | `#3B2D54` |
| Lỗi | `#B3261E` | `#F2B8B5` |
| Thành công | `#1B7F4B` | `#7FD6A0` |
| Cảnh báo | `#A15C00` | `#F5C26B` |
| Thông tin | `#603BC6` | `#CBB6FF` |

### 12.2. Thanh trên cùng và thanh điều hướng

- Ở bốn tab chính, thanh trên cùng có logo và tên **EventHub** bên trái, ảnh đại diện tròn 34 dp của người đang đăng nhập bên phải, cùng một hàng. Chạm ảnh để mở **Hồ sơ**. Lấy ảnh từ `avatar_url` của tài khoản hiện tại, cập nhật ngay sau khi lưu hồ sơ. Dùng ảnh thay thế khi thiếu hoặc tải lỗi.
- Đặt chuông **Thông báo** ngay bên trái ảnh đại diện. Chỉ hiện số trên chuông khi còn thông báo chưa đọc. Danh sách có nhãn chưa đọc, thời điểm gửi và nút **Đánh dấu tất cả đã đọc**.
- Thanh dưới có năm vị trí theo thứ tự **Khám phá** → **Đã đăng ký** → nút **+** → biểu tượng **Quản lý sự kiện** → **Hồ sơ**. Bốn vị trí là tab, nút **+** là thao tác mở form. Đặt nút tím khoảng 52 × 48 dp ở chính giữa thanh, dùng nhãn trợ năng **Tạo sự kiện**. Mục Quản lý có biểu tượng kèm chữ ngắn **Quản lý** như ba mục còn lại, nhãn trợ năng **Quản lý sự kiện**. Không dùng chữ **Sự kiện của tôi**. Trang Quản lý có dòng tiêu đề nhỏ **Quản lý sự kiện** phía trên danh sách. Khám phá và Đã đăng ký không có tiêu đề lớn trong nội dung. Nút **+** không phải một nhánh của `StatefulShellRoute`: ánh xạ chỉ số trên thanh sang chỉ số nhánh, và chạm **+** chỉ mở form, không đổi tab đang chọn. Ở GĐ1 nút **+** đã hiển thị nhưng chưa mở form.
- Màn chi tiết, người đăng ký và các form mở từ tab dùng nút quay lại. Đặt thanh dưới và thanh thao tác chi tiết trong `SafeArea` để chừa vùng điều hướng hệ thống.

### 12.3. Tài khoản và hồ sơ

| Màn hình | Bố cục và thao tác |
|---|---|
| Khởi động | Logo và tên EventHub ở giữa, có chỉ báo khi đang kiểm tra phiên. Nếu lỗi mạng, hiện thông báo có nút **Thử lại**. |
| Đăng nhập | Logo và tiêu đề **Đăng nhập EventHub** cùng căn giữa ở đầu màn. Bên dưới là Email, Mật khẩu, nút **Đăng nhập** toàn chiều rộng và liên kết **Chưa có tài khoản? Đăng ký**. |
| Đăng ký | Logo và tiêu đề **Tạo tài khoản EventHub** cùng căn giữa. Form gồm Họ và tên, Email, Mật khẩu, Xác nhận mật khẩu, nút **Đăng ký** và liên kết quay về Đăng nhập. |
| Hồ sơ | Ảnh đại diện, tên và email trong thẻ hồ sơ. Bên dưới là địa chỉ, **Sửa hồ sơ** và **Đăng xuất**. |
| Sửa hồ sơ | Ảnh đại diện hiện tại hình tròn 90 dp, căn giữa và nằm trên trường **Họ và tên**. Ngay dưới ảnh đặt **Đổi ảnh** và **Xóa ảnh**. Sau đó là Họ và tên, Địa chỉ và nút **Lưu thay đổi**. Khi đổi hoặc bỏ ảnh, cập nhật ảnh xem trước. Chỉ cập nhật ảnh đã lưu trên thanh trên cùng sau khi API xác nhận. |

- Dùng icon con mắt bên trong mép phải từng ô mật khẩu, gồm cả ô xác nhận. Mỗi icon chuyển trạng thái của đúng một ô, mặc định che nội dung. Đổi giữa hình mắt và mắt gạch chéo, đồng thời đặt nhãn trợ năng tương ứng **Hiện mật khẩu** hoặc **Ẩn mật khẩu**. Chừa đủ khoảng trống bên phải phần chữ nhập.

### 12.4. Khám phá và thẻ sự kiện

- Phía dưới thanh EventHub là một hàng gồm ô **Tìm sự kiện, địa điểm…** và nút biểu tượng **Bộ lọc**. Bỏ tiêu đề lớn **Khám phá** ngay trên ô tìm kiếm.
- Dưới ô tìm kiếm đặt một hàng cuộn ngang gồm **Sắp diễn ra**, **Hôm nay**, **Ngày mai**, **Cuối tuần**. Mục chọn dùng nền tím và màu chữ tương phản. Mặc định chọn **Sắp diễn ra**. Bộ lọc trạng thái vẫn nằm trong bảng lọc mở từ dưới.
- Tính các mốc theo ngày Việt Nam. **Hôm nay** và **Ngày mai** gửi cùng một ngày cho `start_date` và `end_date`. **Cuối tuần** dùng thứ Bảy và Chủ nhật của cuối tuần gần nhất chưa qua. Nếu hôm nay là Chủ nhật, dùng Chủ nhật hiện tại làm cả hai đầu. **Sắp diễn ra** dùng phạm vi mặc định của backend. Khi áp dụng bộ lọc nâng cao, dùng khoảng ngày và trạng thái từ bảng lọc. Khi áp dụng bộ lọc nâng cao, bỏ chọn các nút lọc nhanh. Hiện tóm tắt bộ lọc đang áp dụng và nút **Xóa bộ lọc** đưa về **Sắp diễn ra**. Thẻ luôn hiển thị buổi đại diện do API chọn, nên khi lọc theo ngày, ngày trên thẻ có thể khác ngày đang lọc. Đây là hành vi đúng của backend.
- Dùng chung `EventCard` cho ba tab danh sách. Ảnh bìa ở trên, gần tỷ lệ 16:9, phủ chiều rộng nội dung, cắt ảnh vừa khung và bo góc 16 dp. Bên dưới ảnh lần lượt là tên sự kiện, ngày và giờ, địa điểm, nhãn trạng thái. Nền thẻ cùng nền danh sách, không cần viền bao toàn bộ. Nếu thiếu ảnh, dùng khung nền tím gradient kèm logo EventHub vẽ bằng code, không cần file ảnh. Chạm toàn bộ thẻ để mở chi tiết.
- Khám phá hiển thị dữ liệu buổi đại diện từ API. Trong tab Đã đăng ký, giữ một thẻ mỗi sự kiện và chỉ trình bày các ngày đã đăng ký từ `GET /me/registrations`. Bỏ tiêu đề lớn **Đã đăng ký** trong nội dung trang, giữ nhãn điều hướng để người dùng biết đang ở tab nào. Trong tab Quản lý sự kiện, hiển thị sự kiện từ `GET /me/events` và dùng nút **+** ở thanh dưới để tạo.

### 12.5. Chi tiết sự kiện và bảng người đăng ký

1. Thứ tự chi tiết từ trên xuống: **ảnh bìa → tên sự kiện và trạng thái → Lịch trình → Giới thiệu sự kiện → Người tổ chức → thao tác quản lý nếu có**.
2. Trong **Lịch trình**, đặt toàn bộ ngày vào một vùng chọn cuộn ngang. Mỗi nút ngày ghi `dd/MM`. Tô tím ngày đang chọn và đánh dấu trạng thái chọn cho trình đọc màn hình. Nếu mở từ thẻ gắn với một ngày cụ thể và ngày đó thuộc lịch, chọn sẵn ngày đó. Trường hợp khác, chọn ngày sớm nhất chưa kết thúc. Nếu tất cả đã kết thúc, chọn ngày đầu tiên.
3. Ngay dưới hàng chọn ngày hiển thị ngày đầy đủ gồm thứ và `dd/MM/yyyy`, giờ bắt đầu–kết thúc, địa điểm, số chỗ đã đăng ký trên sức chứa. Chạm ngày khác thì cập nhật cả thông tin và nút thao tác cho ngày đó. Dùng nhãn **Lịch trình** và ngày cụ thể. Bỏ nhãn **Các buổi** và **Buổi 1**, **Buổi 2**.
4. Với người tham gia, thanh thao tác cố định dưới màn hình hiển thị ngày đang chọn, số chỗ còn lại hoặc trạng thái **Đã đầy**, **Đã kết thúc**, **Đã hủy**. Hiện **Đăng ký** hoặc **Hủy đăng ký** theo cờ của lịch đang chọn. Khi cả hai cờ đều tắt, chỉ hiển thị thông tin trạng thái: **Đang diễn ra** cho buổi đang diễn ra, và **Bạn đã đăng ký** nếu `my_registration.status = da_dang_ky` mà không thể hủy. Dành đủ khoảng trống để thanh không che nội dung.
5. Thẻ **Người tổ chức** có ảnh tròn khoảng 50 dp bên trái, họ tên và email bên phải. Dùng `creator.avatar_url`. Nếu thiếu ảnh hoặc tải lỗi, hiển thị ảnh thay thế trong cùng khung.
6. Với chủ sự kiện, đặt nút **Người đăng ký** ngay trong vùng ngày đang chọn. Đặt **Sửa sự kiện**, **Hủy sự kiện**, **Xóa sự kiện** ở cuối nội dung cuộn, sau thẻ Người tổ chức. Chỉ hiện thao tác được cờ tương ứng cho phép.
   - Khi buổi đang chọn có `google_place_id`, đặt nút **Chỉ đường** cạnh thông tin địa điểm. Android mở Google Maps hoặc trình duyệt qua Google Maps URL.
7. Màn **Người đăng ký** hiển thị ngày đang chọn, tên sự kiện và bảng. Hàng tiêu đề của khung bảng có **Danh sách người đăng ký** bên trái và chữ nhỏ **Tổng: N người** ở góc trên bên phải. N lấy từ `meta.total`, kể cả khi đang xem một trang khác. Các cột theo thứ tự **STT | Họ và tên | Email | Đăng ký lúc**. STT nối tiếp qua các trang theo công thức `(trang − 1) × per_page + vị trí trong trang`. Cho phép tên và email xuống dòng. Hiển thị ngày và giờ đăng ký trên hai dòng nếu hẹp. Nếu rỗng, hiện **Chưa có người đăng ký ngày này** trong bảng và tổng bằng 0.

### 12.6. Form tạo và sửa sự kiện

- Tiêu đề **Tạo sự kiện** hoặc **Sửa sự kiện** chỉ xuất hiện trên thanh đầu màn hình. Bố cục form gồm **ảnh bìa → Tiêu đề → Mô tả → Lịch trình → nút gửi**. Cho xem trước, thay và xóa ảnh theo mục 6.
- Đặt **+ Thêm ngày** cạnh tiêu đề **Lịch trình**. Mỗi khối ngày gồm bộ chọn ngày, giờ bắt đầu và kết thúc, địa điểm, sức chứa và **Bỏ ngày** nếu được phép. Lịch đã bắt đầu hoặc đã kết thúc hiển thị thông tin và nhãn **Chỉ đọc**.
- Trong bộ chọn ngày, làm mờ và vô hiệu hóa mọi ngày trước hôm nay theo giờ Việt Nam (tính "hôm nay" như mục 4, không dùng ngày của thiết bị). Vẫn cho chọn hôm nay nếu giờ bắt đầu hợp lệ. Khi sửa, ngày trong quá khứ vẫn hiển thị ở khối chỉ đọc với dữ liệu gốc. Lỗi nhập liệu hiển thị ngay dưới trường tương ứng.
- Nút **Tạo sự kiện** hoặc **Lưu thay đổi** nằm cuối form, rộng hết phần nội dung. Trong lúc gửi, vô hiệu hóa nút và hiện chỉ báo tiến độ.

### 12.7. Thông báo và tiêu chí nghiệm thu giao diện

- Toast trượt từ trên xuống, nằm dưới vùng trạng thái hệ thống. Màu đi cùng biểu tượng và nội dung. Thời gian hiển thị khoảng 3 giây. Với lỗi cần xử lý hoặc xác nhận, tiếp tục dùng lỗi tại ô, màn thử lại hoặc hộp thoại theo mục 4 và mục 7.

| Loại | Màu và biểu tượng | Ví dụ nội dung |
|---|---|---|
| Thành công | Xanh lá, dấu tích | Đã đăng ký ngày 05/12/2026. |
| Cảnh báo | Vàng hổ phách, tam giác cảnh báo | Ngày tổ chức này đã có trong lịch. |
| Lỗi | Đỏ, dấu chấm than hoặc dấu nhân | Không tải được danh sách. Kiểm tra kết nối rồi thử lại. |
| Thông tin | Tím, biểu tượng thông tin | Sự kiện này đã bị hủy. |

- Toast chỉ dùng cho kết quả ngắn, không cần quyết định. Cho trình đọc màn hình đọc nội dung toast (live region hoặc `SemanticsService`). Thông báo quan trọng hoặc cần người dùng làm gì đó dùng hộp thoại.
- Viết thông báo tiếng Việt tự nhiên, nêu kết quả hoặc việc người dùng có thể làm tiếp. Không hiện mã lỗi backend dưới dạng nội dung người dùng phải tự giải mã. Lỗi `422` hiển thị đúng ô, kể cả trường của lịch nhiều ngày.
- Khi nghiệm thu, kiểm tra trên màn hình Android hẹp và trong cả hai chế độ màu. Thử hiện/ẩn độc lập hai ô mật khẩu, đổi avatar và nhìn ảnh cập nhật trên thanh EventHub, đổi ngày trong chi tiết và kiểm tra thông tin cập nhật đúng, mở bảng người đăng ký theo từng ngày, thử chọn ngày quá khứ và xác nhận toast hiện từ trên xuống.
